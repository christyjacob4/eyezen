import AppKit
import Observation
import SwiftData

/// Records which app (and tab, window, or Claude Code session) has your attention.
///
/// App switches are event-driven via `NSWorkspace`. A light 5-second sampler
/// handles idle detection and context changes inside an app, such as switching tabs.
@Observable
final class ActivityTracker {
    struct Context: Equatable, Sendable {
        var bundleID: String
        var appName: String
        var title: String?
        var domain: String?
        var url: String?
        var context: String?
        var category: ActivityCategory

        /// Changes to these start a new segment; title changes may update in place.
        func sameSource(as other: Context) -> Bool {
            bundleID == other.bundleID && domain == other.domain && context == other.context
        }
    }

    private(set) var current: Context?
    private(set) var currentStart: Date?
    private(set) var isRunning = false
    private(set) var isUserIdle = false
    /// Bumped whenever stored segments change, so views can refresh.
    private(set) var revision = 0

    @ObservationIgnored private let prefs: Preferences
    @ObservationIgnored private let modelContext: ModelContext
    @ObservationIgnored private let claude: ClaudeCodeMonitor
    @ObservationIgnored let browser = BrowserTabReader()
    @ObservationIgnored private var segment: ActivitySegment?
    @ObservationIgnored private var lastClosed: ActivitySegment?
    @ObservationIgnored private var observers: [(NotificationCenter, NSObjectProtocol)] = []
    @ObservationIgnored private var sampler: Timer?
    @ObservationIgnored private var lastSave = Date.distantPast
    /// Lock, display sleep, system sleep and user switching each suspend tracking independently.
    @ObservationIgnored private var suspendReasons: Set<String> = []
    private var suspended: Bool { !suspendReasons.isEmpty }
    @ObservationIgnored private var resolving = false
    @ObservationIgnored private var refreshPending = false

    @ObservationIgnored var idleThreshold: TimeInterval = 120
    @ObservationIgnored var now: () -> Date = Date.init

    private static let ignoredBundleIDs: Set<String> = [
        "com.apple.loginwindow", "com.apple.ScreenSaver.Engine", "com.apple.UserNotificationCenter",
        "com.apple.SecurityAgent",
    ]

    init(prefs: Preferences, modelContext: ModelContext, claude: ClaudeCodeMonitor) {
        self.prefs = prefs
        self.modelContext = modelContext
        self.claude = claude
    }

    // MARK: Lifecycle

    func start() {
        guard !isRunning else { return }
        isRunning = true
        purgeOldSegments()

        let workspace = NSWorkspace.shared.notificationCenter
        observe(workspace, NSWorkspace.didActivateApplicationNotification) { tracker in
            tracker.refresh(app: NSWorkspace.shared.frontmostApplication, appSwitched: true)
        }
        observe(workspace, NSWorkspace.screensDidSleepNotification) { $0.suspend("display") }
        observe(workspace, NSWorkspace.screensDidWakeNotification) { $0.unsuspend("display") }
        observe(workspace, NSWorkspace.willSleepNotification) { tracker in
            tracker.sleptAt = tracker.now()
            tracker.suspend("system")
        }
        observe(workspace, NSWorkspace.didWakeNotification) { $0.unsuspend("system") }
        observe(workspace, NSWorkspace.sessionDidResignActiveNotification) { $0.suspend("session") }
        observe(workspace, NSWorkspace.sessionDidBecomeActiveNotification) { $0.unsuspend("session") }
        let distributed = DistributedNotificationCenter.default()
        observe(distributed, Notification.Name("com.apple.screenIsLocked")) { $0.suspend("lock") }
        observe(distributed, Notification.Name("com.apple.screenIsUnlocked")) { $0.unsuspend("lock") }

        let timer = Timer(timeInterval: 5, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.sample() }
        }
        timer.tolerance = 1
        RunLoop.main.add(timer, forMode: .common)
        sampler = timer

        refresh(app: NSWorkspace.shared.frontmostApplication, appSwitched: true)
    }

    func stop() {
        guard isRunning else { return }
        closeSegment(at: now())
        sampler?.invalidate()
        sampler = nil
        for (center, token) in observers { center.removeObserver(token) }
        observers.removeAll()
        isRunning = false
        current = nil
        currentStart = nil
    }

    /// Persists the open segment. Call before quitting.
    func flush() {
        if let segment { segment.end = now() }
        save()
    }

    // MARK: Queries

    func segments(on day: Date) -> [ActivitySegment] {
        let start = Calendar.current.startOfDay(for: day)
        guard let end = Calendar.current.date(byAdding: .day, value: 1, to: start) else { return [] }
        let descriptor = FetchDescriptor<ActivitySegment>(
            predicate: #Predicate { $0.start >= start && $0.start < end },
            sortBy: [SortDescriptor(\.start)]
        )
        return (try? modelContext.fetch(descriptor)) ?? []
    }

    func records(on day: Date) -> [SegmentRecord] {
        let t = now()
        let overrides = prefs.categoryOverrides
        return SegmentRecord.withoutOverlaps(segments(on: day).map { segment in
            var record = SegmentRecord(segment, overrides: overrides)
            if segment === self.segment { record.end = max(record.end, t) }
            return record
        })
    }

    /// What was recorded between two times, such as a day print's 5-am-to-5-am window.
    func records(from start: Date, to end: Date) -> [SegmentRecord] {
        // A stretch can begin before the window opens; none runs for hours, so look back a little.
        let lookback = start.addingTimeInterval(-6 * 3600)
        let descriptor = FetchDescriptor<ActivitySegment>(
            predicate: #Predicate { $0.start >= lookback && $0.start < end },
            sortBy: [SortDescriptor(\.start)]
        )
        let t = now()
        let overrides = prefs.categoryOverrides
        let records = ((try? modelContext.fetch(descriptor)) ?? []).map { segment in
            var record = SegmentRecord(segment, overrides: overrides)
            if segment === self.segment { record.end = max(record.end, t) }
            return record
        }
        return SegmentRecord.withoutOverlaps(records).filter { $0.end > start }
    }

    /// When the oldest activity still kept began.
    func firstRecordedDate() -> Date? {
        var descriptor = FetchDescriptor<ActivitySegment>(sortBy: [SortDescriptor(\.start)])
        descriptor.fetchLimit = 1
        return (try? modelContext.fetch(descriptor))?.first?.start
    }

    /// Files an app under a category of your choosing, or back under the catalog's with nil.
    /// It applies to every day, so the dashboards redraw.
    func setCategory(_ category: ActivityCategory?, forApp bundleID: String) {
        prefs.appCategories[bundleID] = category?.rawValue
        revision += 1
    }

    /// Files a site (and its subdomains) under a category of your choosing, or back under
    /// the catalog's with nil.
    func setCategory(_ category: ActivityCategory?, forSite domain: String) {
        prefs.siteCategories[domain] = category?.rawValue
        revision += 1
    }

    func deleteAll() {
        closeSegment(at: now())
        try? modelContext.delete(model: ActivitySegment.self)
        save()
        lastClosed = nil
        revision += 1
        refresh(app: NSWorkspace.shared.frontmostApplication, appSwitched: true)
    }

    // MARK: Sampling

    private func sample() {
        guard isRunning else { return }
        if suspended {
            // The notification that ends a pause doesn't always come: waking from sleep can
            // leave "the display slept" unanswered, which once stopped recording for hours.
            // So check what's actually true, and pick up again once nothing holds.
            suspendReasons = Self.reasonsStillHolding(suspendReasons, away: SystemActivity.awayState(),
                                                      sleptAt: sleptAt, now: now())
            guard !suspended else { return }
            refresh(app: NSWorkspace.shared.frontmostApplication, appSwitched: true)
            return
        }
        let t = now()
        let idle = SystemActivity.idleSeconds()

        if idle >= idleThreshold {
            if !isUserIdle {
                isUserIdle = true
                closeSegment(at: t.addingTimeInterval(-idle))
            }
            return
        }
        if isUserIdle {
            isUserIdle = false
        }

        if let segment {
            segment.end = t
            if t.timeIntervalSince(lastSave) > 60 { save() }
        }
        refresh(app: NSWorkspace.shared.frontmostApplication)
    }

    private var canRecord: Bool { isRunning && !suspended && !isUserIdle && prefs.trackingEnabled }

    private func refresh(app: NSRunningApplication?, appSwitched: Bool = false) {
        guard canRecord else {
            if !prefs.trackingEnabled { closeSegment(at: now()) }
            return
        }
        // One lookup at a time; a switch that lands mid-lookup is picked up right after.
        guard !resolving else {
            refreshPending = true
            return
        }
        resolving = true
        Task {
            let context = await resolve(app, appSwitched: appSwitched)
            resolving = false
            // The screen may have locked, or the user gone idle, while we were looking.
            if canRecord { apply(context) }
            if refreshPending {
                refreshPending = false
                refresh(app: NSWorkspace.shared.frontmostApplication, appSwitched: true)
            }
        }
    }

    private func resolve(_ app: NSRunningApplication?, appSwitched: Bool) async -> Context? {
        guard let app, let bundleID = app.bundleIdentifier,
              !Self.ignoredBundleIDs.contains(bundleID),
              bundleID != Bundle.main.bundleIdentifier, // Eyezen itself (break screen, dashboard)
              !prefs.excludedBundleIDs.contains(bundleID) else { return nil }

        let appName = app.localizedName ?? bundleID
        var title: String?
        var url: String?
        var domain: String?
        var extra: String?

        let isBrowser = AppCatalog.isBrowser(bundleID)
        // Cheap (Accessibility, 0.25 s cap). For browsers it doubles as a change signal,
        // so the slower Apple Event only runs when the tab actually changed.
        let windowTitle = (isBrowser || (prefs.trackWindowTitles && AppCatalog.wantsTitle(bundleID)))
            ? WindowTitleReader.focusedWindowTitle(pid: app.processIdentifier) : nil

        // A private window shows as just that: no site, page title or address. Safari and
        // Firefox say so in the window's title, so the tab isn't even asked for; Chrome's
        // family says so when asked.
        var isPrivate = isBrowser && BrowserTabReader.isPrivateWindowTitle(windowTitle)
        if prefs.trackBrowserTabs, isBrowser, !isPrivate,
           let tab = await browser.activeTab(bundleID: bundleID, pid: app.processIdentifier,
                                             windowTitle: windowTitle, force: appSwitched) {
            isPrivate = tab.isPrivate
            if !isPrivate {
                url = tab.url
                domain = AppCatalog.domain(from: tab.url)
                title = tab.title
            }
        }
        if !isPrivate, title == nil, prefs.trackWindowTitles, AppCatalog.wantsTitle(bundleID) {
            title = windowTitle
        }
        if AppCatalog.terminals.contains(bundleID), prefs.trackClaudeCode, let live = await claude.liveSession() {
            extra = "Claude Code · \(live.projectName)"
            title = live.title
        }

        let category = AppCatalog.category(bundleID: bundleID, domain: domain, context: extra,
                                           declaredType: SystemActivity.categoryType(of: app),
                                           overrides: prefs.categoryOverrides)

        return Context(
            bundleID: bundleID,
            appName: appName,
            title: isPrivate ? BrowserTabReader.privateTitle
                : prefs.trackWindowTitles ? AppCatalog.cleanTitle(title, appName: appName) : nil,
            domain: domain,
            url: prefs.storeFullURLs ? url : nil,
            context: extra,
            category: category
        )
    }

    private func apply(_ context: Context?) {
        let t = now()
        guard let context else {
            closeSegment(at: t)
            return
        }
        if let current, let segment, current.sameSource(as: context) {
            segment.end = t
            if current.title != context.title {
                // Brief titles are replaced in place to avoid fragmenting the timeline.
                if t.timeIntervalSince(segment.start) < 20 {
                    segment.title = context.title
                    self.current = context
                } else {
                    openSegment(context, at: t)
                }
            }
            return
        }
        openSegment(context, at: t)
    }

    // MARK: Segments

    private func openSegment(_ context: Context, at time: Date) {
        closeSegment(at: time)

        // Re-open the previous segment after a quick detour.
        if let previous = lastClosed, time.timeIntervalSince(previous.end) < 15,
           previous.bundleID == context.bundleID, previous.domain == context.domain,
           previous.context == context.context, previous.title == context.title {
            previous.end = time
            segment = previous
        } else {
            let new = ActivitySegment(
                start: time, end: time, bundleID: context.bundleID, appName: context.appName,
                title: context.title, domain: context.domain, url: context.url,
                context: context.context, category: context.category.rawValue
            )
            modelContext.insert(new)
            segment = new
        }
        current = context
        currentStart = segment?.start
        revision += 1
    }

    private func closeSegment(at time: Date) {
        guard let segment else { return }
        segment.end = max(segment.start, min(time, now()))
        if segment.duration < 3 {
            modelContext.delete(segment)
            lastClosed = nil
        } else {
            lastClosed = segment
        }
        self.segment = nil
        current = nil
        currentStart = nil
        save()
        revision += 1
    }

    /// When the Mac last said it was going to sleep.
    @ObservationIgnored private var sleptAt: Date?

    /// The pause reasons that still hold, given what's true now. Going to sleep holds for a
    /// minute after the Mac said so (it may not be asleep yet); any later, the Mac is clearly
    /// awake and running this.
    nonisolated static func reasonsStillHolding(_ reasons: Set<String>, away: SystemActivity.AwayState,
                                                sleptAt: Date?, now: Date) -> Set<String> {
        reasons.filter { reason in
            switch reason {
            case "display": away.displaysAsleep
            case "lock": away.screenLocked
            case "session": away.sessionInactive
            case "system": sleptAt.map { now.timeIntervalSince($0) < 60 } ?? false
            default: false
            }
        }
    }

    private func suspend(_ reason: String) {
        if !suspended { closeSegment(at: now()) }
        suspendReasons.insert(reason)
    }

    private func unsuspend(_ reason: String) {
        guard suspendReasons.remove(reason) != nil, !suspended else { return }
        refresh(app: NSWorkspace.shared.frontmostApplication, appSwitched: true)
    }

    private func purgeOldSegments() {
        let days = max(7, prefs.retentionDays)
        guard let cutoff = Calendar.current.date(byAdding: .day, value: -days, to: now()) else { return }
        try? modelContext.delete(model: ActivitySegment.self, where: #Predicate { $0.end < cutoff })
        save()
    }

    private func save() {
        lastSave = now()
        guard modelContext.hasChanges else { return }
        do { try modelContext.save() } catch { print("ActivityTracker: save failed: \(error)") }
    }

    private func observe(_ center: NotificationCenter, _ name: Notification.Name,
                         _ handler: @escaping @MainActor (ActivityTracker) -> Void) {
        let token = center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                handler(self)
            }
        }
        observers.append((center, token))
    }
}
