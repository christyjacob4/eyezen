import Foundation

/// A value copy of an `ActivitySegment`, so aggregation is pure and testable.
struct SegmentRecord: Hashable, Sendable {
    var start: Date
    var end: Date
    var bundleID: String
    var appName: String
    var title: String?
    var domain: String?
    var context: String?
    var category: ActivityCategory

    var duration: TimeInterval { max(0, end.timeIntervalSince(start)) }

    /// What to show under the app name: the site, the Claude Code project, or the window title.
    var detail: String? { context ?? domain ?? title }

    init(start: Date, end: Date, bundleID: String, appName: String, title: String? = nil,
         domain: String? = nil, context: String? = nil, category: ActivityCategory) {
        self.start = start
        self.end = end
        self.bundleID = bundleID
        self.appName = appName
        self.title = title
        self.domain = domain
        self.context = context
        self.category = category
    }

    /// The category is worked out again from what was recorded, so a better catalog, or your
    /// own choice for an app or site, applies to past days too. An app nothing knows about any
    /// more (say it's been deleted) keeps what it was filed under at the time.
    init(_ segment: ActivitySegment, overrides: CategoryOverrides = .none) {
        var category = AppCatalog.category(bundleID: segment.bundleID, domain: segment.domain, context: segment.context,
                                           declaredType: AppCatalog.declaredCategoryType(segment.bundleID),
                                           overrides: overrides)
        if category == .other, overrides.chosen(bundleID: segment.bundleID, domain: segment.domain) == nil {
            category = ActivityCategory(rawValue: segment.category) ?? .other
        }
        self.init(start: segment.start, end: segment.end, bundleID: segment.bundleID, appName: segment.appName,
                  title: segment.title, domain: segment.domain, context: segment.context, category: category)
    }
}

extension SegmentRecord {
    /// Only one app is in front at a time, so stretches that overlap are duplicates (say, from
    /// two copies of Eyezen recording at once). The earlier one wins; later ones are trimmed to
    /// start where it ends, or dropped if it covers them, so no time is counted twice.
    static func withoutOverlaps(_ records: [SegmentRecord]) -> [SegmentRecord] {
        var result: [SegmentRecord] = []
        var reached = Date.distantPast
        for var record in records.sorted(by: { $0.start < $1.start }) {
            guard record.end > reached else { continue }
            if record.start < reached { record.start = reached }
            result.append(record)
            reached = record.end
        }
        return result
    }
}

struct ActivitySummary: Sendable {
    struct AppUsage: Identifiable, Sendable {
        var id: String { bundleID }
        let bundleID: String
        let appName: String
        let category: ActivityCategory
        let duration: TimeInterval
        /// Sites, projects or titles inside this app, longest first.
        let details: [Usage]

        /// One or two of the top details, kept short enough for a single line.
        var subtitle: String? {
            let top = details.prefix(2).map(\.label)
            guard let first = top.first else { return nil }
            if top.count == 2, top.allSatisfy({ $0.count <= 22 }) { return top.joined(separator: " · ") }
            return first
        }
    }

    struct Usage: Identifiable, Hashable, Sendable {
        var id: String { label }
        let label: String
        let duration: TimeInterval
    }

    struct DomainUsage: Identifiable, Sendable {
        var id: String { domain }
        let domain: String
        let category: ActivityCategory
        let duration: TimeInterval
        let topTitle: String?
    }

    struct HourSlice: Identifiable, Sendable {
        var id: String { "\(hour)-\(category.rawValue)" }
        let hour: Int
        let category: ActivityCategory
        let duration: TimeInterval
    }

    struct CategoryUsage: Identifiable, Sendable {
        var id: String { category.rawValue }
        let category: ActivityCategory
        let duration: TimeInterval
    }

    let total: TimeInterval
    let apps: [AppUsage]
    let domains: [DomainUsage]
    let hours: [HourSlice]
    let categories: [CategoryUsage]
    let firstActivity: Date?
    let lastActivity: Date?

    static let empty = ActivitySummary(total: 0, apps: [], domains: [], hours: [], categories: [],
                                       firstActivity: nil, lastActivity: nil)

    static func make(from records: [SegmentRecord], calendar: Calendar = .current) -> ActivitySummary {
        let records = records.filter { $0.duration > 0 }
        guard !records.isEmpty else { return .empty }

        var appTotals: [String: (name: String, category: ActivityCategory, duration: TimeInterval, details: [String: TimeInterval])] = [:]
        var domainTotals: [String: (category: ActivityCategory, duration: TimeInterval, titles: [String: TimeInterval])] = [:]
        var hourTotals: [Int: [ActivityCategory: TimeInterval]] = [:]
        var categoryTotals: [ActivityCategory: TimeInterval] = [:]

        for r in records {
            var app = appTotals[r.bundleID] ?? (r.appName, r.category, 0, [:])
            app.duration += r.duration
            if let detail = r.detail { app.details[detail, default: 0] += r.duration }
            appTotals[r.bundleID] = app

            if let domain = r.domain {
                var d = domainTotals[domain] ?? (r.category, 0, [:])
                d.duration += r.duration
                if let title = r.title { d.titles[title, default: 0] += r.duration }
                domainTotals[domain] = d
            }

            categoryTotals[r.category, default: 0] += r.duration

            // Split across hour boundaries for the timeline.
            var cursor = r.start
            while cursor < r.end {
                let hourStart = calendar.dateInterval(of: .hour, for: cursor)?.start ?? cursor
                let hourEnd = calendar.date(byAdding: .hour, value: 1, to: hourStart) ?? r.end
                let sliceEnd = min(hourEnd, r.end)
                let hour = calendar.component(.hour, from: cursor)
                hourTotals[hour, default: [:]][r.category, default: 0] += sliceEnd.timeIntervalSince(cursor)
                cursor = sliceEnd
            }
        }

        let apps = appTotals.map { id, v in
            AppUsage(bundleID: id, appName: v.name, category: v.category, duration: v.duration,
                     details: v.details.map { Usage(label: $0.key, duration: $0.value) }.sorted { $0.duration > $1.duration })
        }.sorted { $0.duration > $1.duration }

        let domains = domainTotals.map { domain, v in
            DomainUsage(domain: domain, category: v.category, duration: v.duration,
                        topTitle: v.titles.max { $0.value < $1.value }?.key)
        }.sorted { $0.duration > $1.duration }

        let hours = hourTotals.flatMap { hour, cats in
            cats.map { HourSlice(hour: hour, category: $0.key, duration: $0.value) }
        }.sorted { ($0.hour, $0.category.rawValue) < ($1.hour, $1.category.rawValue) }

        let categories = categoryTotals.filter { $0.value >= 1 }.map { CategoryUsage(category: $0.key, duration: $0.value) }
            .sorted { $0.duration > $1.duration }

        return ActivitySummary(
            total: records.reduce(0) { $0 + $1.duration },
            apps: apps,
            domains: domains,
            hours: hours,
            categories: categories,
            firstActivity: records.map(\.start).min(),
            lastActivity: records.map(\.end).max()
        )
    }
}
