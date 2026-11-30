import Foundation
import Testing
@testable import eyezen

@Suite("Activity insights")
struct ActivityInsightsTests {
    private let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()

    private func at(_ hour: Int, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 11, day: 20, hour: hour, minute: minute))!
    }

    @Test func aggregatesAppsSitesAndCategories() {
        let records = [
            SegmentRecord(start: at(9), end: at(9, 30), bundleID: "com.apple.dt.Xcode", appName: "Xcode",
                          title: "TimerEngine.swift", category: .coding),
            SegmentRecord(start: at(9, 30), end: at(9, 50), bundleID: "com.google.Chrome", appName: "Chrome",
                          title: "PR #12", domain: "github.com", category: .coding),
            SegmentRecord(start: at(9, 50), end: at(10), bundleID: "com.google.Chrome", appName: "Chrome",
                          title: "Lo-fi", domain: "youtube.com", category: .entertainment),
            SegmentRecord(start: at(10), end: at(10, 5), bundleID: "com.google.Chrome", appName: "Chrome",
                          title: "PR #13", domain: "github.com", category: .coding),
        ]
        let summary = ActivitySummary.make(from: records, calendar: calendar)

        #expect(summary.total == 65 * 60)
        #expect(summary.apps.map(\.appName) == ["Chrome", "Xcode"])
        #expect(summary.apps[0].duration == 35 * 60)
        #expect(summary.apps[0].details.first?.label == "github.com")
        #expect(summary.domains.map(\.domain) == ["github.com", "youtube.com"])
        #expect(summary.domains[0].duration == 25 * 60)
        #expect(summary.domains[0].topTitle == "PR #12")
        #expect(summary.categories.first?.category == .coding)
        #expect(summary.firstActivity == at(9))
        #expect(summary.lastActivity == at(10, 5))
    }

    @Test func splitsSegmentsAcrossHourBoundaries() {
        let records = [
            SegmentRecord(start: at(9, 40), end: at(11, 10), bundleID: "a", appName: "A", category: .writing),
        ]
        let summary = ActivitySummary.make(from: records, calendar: calendar)
        let byHour = Dictionary(uniqueKeysWithValues: summary.hours.map { ($0.hour, $0.duration) })
        #expect(byHour == [9: 20 * 60, 10: 60 * 60, 11: 10 * 60])
    }

    @Test func emptyInputGivesEmptySummary() {
        let summary = ActivitySummary.make(from: [])
        #expect(summary.total == 0)
        #expect(summary.apps.isEmpty)
    }

    @Test func detailPrefersContextThenDomainThenTitle() {
        var r = SegmentRecord(start: at(9), end: at(10), bundleID: "x", appName: "X", title: "t", category: .other)
        #expect(r.detail == "t")
        r.domain = "github.com"
        #expect(r.detail == "github.com")
        r.context = "Claude Code · eyezen"
        #expect(r.detail == "Claude Code · eyezen")
    }
}

@Suite("App catalog")
struct AppCatalogTests {
    @Test func extractsDomains() {
        #expect(AppCatalog.domain(from: "https://www.github.com/christyjacob4/eyezen") == "github.com")
        #expect(AppCatalog.domain(from: "http://localhost:3000/") == "localhost")
        #expect(AppCatalog.domain(from: "https://Docs.Google.com/document") == "docs.google.com")
        #expect(AppCatalog.domain(from: "chrome://settings") == nil)
        #expect(AppCatalog.domain(from: "") == nil)
        #expect(AppCatalog.domain(from: nil) == nil)
    }

    @Test func categorizesBySiteThenApp() {
        #expect(AppCatalog.category(bundleID: "com.google.Chrome", domain: "youtube.com") == .entertainment)
        #expect(AppCatalog.category(bundleID: "com.google.Chrome", domain: "gist.github.com") == .coding)
        #expect(AppCatalog.category(bundleID: "com.google.Chrome", domain: "example.org") == .research)
        #expect(AppCatalog.category(bundleID: "com.google.Chrome", domain: nil) == .research)
        #expect(AppCatalog.category(bundleID: "com.apple.dt.Xcode", domain: nil) == .coding)
        #expect(AppCatalog.category(bundleID: "com.unknown.app", domain: nil) == .other)
    }

    @Test func everyKindOfAppHasACategoryBeforeOther() {
        // Browsers count as browsing, even before Eyezen can see the tab.
        #expect(AppCatalog.category(bundleID: "ai.perplexity.comet", domain: nil) == .research)
        // AI chat, in its apps and on its sites.
        #expect(AppCatalog.category(bundleID: "com.openai.chat", domain: nil) == .ai)
        #expect(AppCatalog.category(bundleID: "com.google.Chrome", domain: "claude.ai") == .ai)
        // Calendars and trackers are planning, the Finder and settings utilities.
        #expect(AppCatalog.category(bundleID: "com.linear", domain: nil) == .planning)
        #expect(AppCatalog.category(bundleID: "com.google.Chrome", domain: "acme.atlassian.net") == .planning)
        #expect(AppCatalog.category(bundleID: "com.apple.finder", domain: nil) == .utilities)
        // Any Apple app not listed is a utility; a vendor prefix covers a whole suite.
        #expect(AppCatalog.category(bundleID: "com.apple.FontBook", domain: nil) == .utilities)
        #expect(AppCatalog.category(bundleID: "com.jetbrains.rustrover", domain: nil) == .coding)
        // An unknown app goes by the App Store category it declares.
        #expect(AppCatalog.category(bundleID: "com.unknown.app", domain: nil,
                                    declaredType: "public.app-category.productivity") == .planning)
        #expect(AppCatalog.category(bundleID: "com.unknown.app", domain: nil,
                                    declaredType: "public.app-category.puzzle-games") == .entertainment)
        // A Claude Code session is coding whatever the terminal is.
        #expect(AppCatalog.category(bundleID: "com.mitchellh.ghostty", domain: nil, context: "Claude Code · eyezen") == .coding)
    }

    @Test func yourChoiceComesBeforeTheCatalog() {
        let overrides = CategoryOverrides(apps: ["com.tinyspeck.slackmacgap": .planning, "com.unknown.app": .design],
                                          sites: ["github.com": .research])
        #expect(AppCatalog.category(bundleID: "com.tinyspeck.slackmacgap", domain: nil, overrides: overrides) == .planning)
        #expect(AppCatalog.category(bundleID: "com.unknown.app", domain: nil, overrides: overrides) == .design)
        // A site choice covers its subdomains, and a browser's choice doesn't touch its sites.
        #expect(AppCatalog.category(bundleID: "com.google.Chrome", domain: "gist.github.com", overrides: overrides) == .research)
        #expect(AppCatalog.category(bundleID: "com.google.Chrome", domain: "youtube.com", overrides: overrides) == .entertainment)
    }

    @Test func pastActivityPicksUpABetterCatalogAndYourChoices() {
        // Recorded as Other before Eyezen knew Comet was a browser.
        let comet = ActivitySegment(start: .now, end: .now, bundleID: "ai.perplexity.comet", appName: "Comet", category: "other")
        #expect(SegmentRecord(comet).category == .research)
        // An app nothing knows any more keeps what it was filed under.
        let gone = ActivitySegment(start: .now, end: .now, bundleID: "com.deleted.app", appName: "Gone", category: "writing")
        #expect(SegmentRecord(gone).category == .writing)
        // Unless you've chosen otherwise, Other included.
        let mine = CategoryOverrides(apps: ["com.deleted.app": .other])
        #expect(SegmentRecord(gone, overrides: mine).category == .other)
    }

    @Test func cleansTitles() {
        #expect(AppCatalog.cleanTitle("Pull requests - Google Chrome", appName: "Google Chrome") == "Pull requests")
        #expect(AppCatalog.cleanTitle("✳ Redesign the menu bar", appName: "Ghostty") == "Redesign the menu bar")
        #expect(AppCatalog.cleanTitle("   ", appName: "X") == nil)
        #expect(AppCatalog.cleanTitle(nil, appName: "X") == nil)
    }

    @Test func knowsBrowserFamilies() {
        #expect(AppCatalog.browsers["com.apple.Safari"] == .safari)
        #expect(AppCatalog.browsers["company.thebrowser.Browser"] == .chromium)
        #expect(AppCatalog.browsers["ai.perplexity.comet"] == .chromium)
        #expect(AppCatalog.browsers["org.mozilla.firefox"] == .accessibility)
    }

    @Test func readsAnUnknownBrowsersTabsTheWayItsScriptingDictionarySays() {
        let chromium = #"<class name="window"><property name="active tab" code="acTa" type="tab"/></class>"#
        let safari = #"<class name="window"><property name="current tab" code="cTab" type="tab"/></class>"#
        #expect(BrowserFamily.from(scriptingDefinition: chromium) == .chromium)
        #expect(BrowserFamily.from(scriptingDefinition: safari) == .safari)
        #expect(BrowserFamily.from(scriptingDefinition: #"<class name="document"/>"#) == .accessibility)
        #expect(BrowserFamily.from(scriptingDefinition: nil) == .accessibility)
    }

    @Test func terminalsThatOpenWebLinksArentBrowsers() {
        // iTerm opens web links and HTML files, and its dictionary has a "current tab".
        #expect(!AppCatalog.isBrowser("com.googlecode.iterm2"))
        #expect(AppCatalog.isBrowser("com.google.Chrome"))
    }

    @Test func overlappingStretchesAreCountedOnce() {
        let at = { (minute: Int) in Date(timeIntervalSinceReferenceDate: TimeInterval(minute * 60)) }
        let record = { (start: Int, end: Int, app: String) in
            SegmentRecord(start: at(start), end: at(end), bundleID: app, appName: app, category: .coding)
        }
        let cleaned = SegmentRecord.withoutOverlaps([
            record(0, 30, "A"),
            record(0, 30, "A"),   // the same stretch twice, from two copies recording
            record(20, 50, "B"),  // overlaps the end of the first
            record(35, 45, "C"),  // inside B
            record(60, 70, "D"),
        ])
        #expect(cleaned.map(\.bundleID) == ["A", "B", "D"])
        #expect(cleaned[1].start == at(30) && cleaned[1].end == at(50))
        #expect(cleaned.reduce(0) { $0 + $1.duration } == 60 * 60)
    }

    @Test func recordingPicksUpAgainWhenAPauseNoLongerHolds() {
        let now = Date(timeIntervalSinceReferenceDate: 10_000)
        let awake = SystemActivity.AwayState()
        // Woke from sleep, but "the display woke" never came: nothing holds any more.
        #expect(ActivityTracker.reasonsStillHolding(["display", "system"], away: awake,
                                                    sleptAt: now.addingTimeInterval(-4 * 3600), now: now).isEmpty)
        // Still locked: that one holds.
        var locked = awake
        locked.screenLocked = true
        #expect(ActivityTracker.reasonsStillHolding(["lock", "display"], away: locked, sleptAt: nil, now: now) == ["lock"])
        // Just told it's going to sleep: hold on, it may not be asleep yet.
        #expect(ActivityTracker.reasonsStillHolding(["system"], away: awake,
                                                    sleptAt: now.addingTimeInterval(-5), now: now) == ["system"])
    }
}

@Suite("Site icons")
struct SiteIconTests {
    @Test func onlyPublicSitesAreAskedForTheirIcon() {
        for domain in ["youtube.com", "app.azad.pro", "amazon.ae", "news.ycombinator.com", "my-site.co.uk"] {
            #expect(SiteIcons.isFetchable(domain), "\(domain)")
        }
        for domain in ["localhost", "192.168.1.20", "printer.local", "dev.localhost", "nas.lan", "", ".com", "a b.com", "café.fr"] {
            #expect(!SiteIcons.isFetchable(domain), "\(domain)")
        }
    }

    @Test func aWebPageIsNotAnIcon() {
        // Plenty of sites answer a missing favicon with their 404 page.
        #expect(!SiteIcons.isImage(Data("<!doctype html><title>Not found</title>".utf8)))
        #expect(!SiteIcons.isImage(Data()))
        // A 1×1 PNG is.
        let png = Data(base64Encoded: "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8DwHwAFBQIAX8jx0gAAAABJRU5ErkJggg==")!
        #expect(SiteIcons.isImage(png))
    }

    @Test func siteIconsAreOnUnlessTurnedOff() {
        let name = "eyezen.tests.siteicons"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        defer { defaults.removePersistentDomain(forName: name) }
        let prefs = Preferences(defaults: defaults)
        #expect(prefs.showSiteIcons)
        prefs.showSiteIcons = false
        #expect(!Preferences(defaults: defaults).showSiteIcons)
    }
}

@Suite("Private browsing")
struct PrivateBrowsingTests {
    @Test func safariAndFirefoxPrivateWindowsAreRecognisedByTheirTitles() {
        #expect(BrowserTabReader.isPrivateWindowTitle("Apple, Private Browsing"))
        #expect(BrowserTabReader.isPrivateWindowTitle("Start Page — Private Browsing"))
        #expect(BrowserTabReader.isPrivateWindowTitle("GitHub — Mozilla Firefox Private Browsing"))
        #expect(BrowserTabReader.isPrivateWindowTitle("Private Browsing"))
    }

    @Test func ordinaryWindowsAreNot() {
        #expect(!BrowserTabReader.isPrivateWindowTitle("YouTube"))
        #expect(!BrowserTabReader.isPrivateWindowTitle("Private Browsing tips — Apple Support"))
        #expect(!BrowserTabReader.isPrivateWindowTitle(nil))
        #expect(!BrowserTabReader.isPrivateWindowTitle(""))
    }
}
