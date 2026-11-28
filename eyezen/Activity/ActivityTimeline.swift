import Foundation

/// The Activity page's timeline: raw segments, often only seconds long, turned into
/// stretches you can read. Consecutive segments of the same app on the same site or Claude
/// Code project merge across short gaps; a brief detour that's left within moments folds
/// into the stretch around it; other switches under a minute gather into one row.
/// Pure, so it's unit-tested.
struct ActivityTimeline: Sendable {
    /// Time spent in one app on one site or Claude Code project.
    struct Stretch: Identifiable, Hashable, Sendable {
        let id: String
        let bundleID: String
        let appName: String
        let category: ActivityCategory
        /// The Claude Code project, e.g. "Claude Code · eyezen".
        let context: String?
        let domain: String?
        let start: Date
        let end: Date
        /// Time actually spent in it; detours aren't counted.
        let active: TimeInterval
        let entries: [SegmentRecord]
        /// Brief visits elsewhere that interrupted it.
        let detours: [SegmentRecord]
        /// Window and tab titles, longest first.
        let titles: [Title]
    }

    struct Title: Hashable, Sendable {
        let text: String
        let duration: TimeInterval
    }

    /// Switches under a minute between other stretches, gathered into one row.
    struct Switches: Identifiable, Hashable, Sendable {
        let id: String
        let entries: [SegmentRecord]

        var start: Date { entries.first?.start ?? .distantPast }
        var end: Date { entries.last?.end ?? .distantPast }
        var total: TimeInterval { entries.reduce(0) { $0 + $1.duration } }

        /// Each app once, in the order they came up.
        var apps: [(bundleID: String, name: String)] {
            var seen = Set<String>()
            return entries.compactMap { seen.insert($0.bundleID).inserted ? ($0.bundleID, $0.appName) : nil }
        }
    }

    enum Item: Identifiable, Hashable, Sendable {
        case stretch(Stretch)
        case switches(Switches)

        var id: String {
            switch self {
            case .stretch(let stretch): stretch.id
            case .switches(let switches): switches.id
            }
        }

        var start: Date {
            switch self {
            case .stretch(let stretch): stretch.start
            case .switches(let switches): switches.start
            }
        }

        var end: Date {
            switch self {
            case .stretch(let stretch): stretch.end
            case .switches(let switches): switches.end
            }
        }

        var duration: TimeInterval {
            switch self {
            case .stretch(let stretch): stretch.active
            case .switches(let switches): switches.total
            }
        }
    }

    /// The items that started in one hour, newest first.
    struct Hour: Identifiable, Sendable {
        var id: Date { start }
        let start: Date
        let items: [Item]
    }

    /// Chronological.
    let items: [Item]

    static let empty = ActivityTimeline(items: [])

    /// Same app and subject this close together count as one stretch.
    static let mergeGap: TimeInterval = 120
    /// Anything shorter is a quick switch rather than a stretch of its own.
    static let quickSwitch: TimeInterval = 60
    /// A detour folds into the stretch around it when that stretch resumes this soon.
    static let detourWindow: TimeInterval = 300
    /// Quick switches further apart than this start a new row.
    static let switchesGap: TimeInterval = 600

    var stretchCount: Int { items.count(where: { if case .stretch = $0 { true } else { false } }) }

    /// Raw segments folded into detours and quick-switch rows.
    var foldedCount: Int {
        items.reduce(0) { total, item in
            switch item {
            case .stretch(let stretch): total + stretch.detours.count
            case .switches(let switches): total + switches.entries.count
            }
        }
    }

    /// The longest stretch.
    var longest: Stretch? {
        items.compactMap { if case .stretch(let s) = $0 { s } else { nil } }.max { $0.active < $1.active }
    }

    /// The item at a moment, for the day ribbon's hover.
    func item(at time: Date) -> Item? {
        items.first { $0.start <= time && time < $0.end }
    }

    // MARK: Building

    private struct Run {
        var key: String
        var records: [SegmentRecord]
        var detours: [SegmentRecord] = []

        var start: Date { records[0].start }
        var end: Date { records[records.count - 1].end }
        var active: TimeInterval { records.reduce(0) { $0 + $1.duration } }
    }

    private static func key(_ record: SegmentRecord) -> String {
        "\(record.bundleID)|\(record.context ?? record.domain ?? "")"
    }

    static func make(_ records: [SegmentRecord]) -> ActivityTimeline {
        let sorted = records.filter { $0.duration > 0 }.sorted { $0.start < $1.start }

        // 1. The same app and subject across short gaps is one run.
        var runs: [Run] = []
        for record in sorted {
            let key = key(record)
            if let last = runs.last, last.key == key, record.start.timeIntervalSince(last.end) <= mergeGap {
                runs[runs.count - 1].records.append(record)
            } else {
                runs.append(Run(key: key, records: [record]))
            }
        }

        // 2. Brief detours fold into the run around them: A, b, c, A becomes one A when b and c
        //    are quick and A resumes soon after.
        var index = 1
        while index < runs.count - 1 {
            var last = index
            while last < runs.count - 1, runs[last].active < quickSwitch { last += 1 }
            let before = runs[index - 1], after = runs[last]
            if last > index, runs[index].active < quickSwitch, before.key == after.key,
               after.start.timeIntervalSince(before.end) <= detourWindow {
                var merged = before
                for detour in runs[index..<last] { merged.detours += detour.records + detour.detours }
                merged.records += after.records
                merged.detours += after.detours
                runs.replaceSubrange((index - 1)...last, with: [merged])
                index = max(1, index - 1)
            } else {
                index += 1
            }
        }

        // 3. What's still under a minute gathers into quick-switch rows.
        var items: [Item] = []
        var pending: [SegmentRecord] = []
        func flush() {
            guard let first = pending.first else { return }
            items.append(.switches(Switches(id: "switches-\(Int(first.start.timeIntervalSinceReferenceDate))", entries: pending)))
            pending = []
        }
        for run in runs {
            if run.active < quickSwitch {
                if let previous = pending.last, run.start.timeIntervalSince(previous.end) > switchesGap { flush() }
                pending += (run.records + run.detours).sorted { $0.start < $1.start }
            } else {
                flush()
                items.append(.stretch(stretch(from: run)))
            }
        }
        flush()
        return ActivityTimeline(items: items)
    }

    private static func stretch(from run: Run) -> Stretch {
        let first = run.records[0]
        var byCategory: [ActivityCategory: TimeInterval] = [:]
        var byTitle: [String: TimeInterval] = [:]
        for record in run.records {
            byCategory[record.category, default: 0] += record.duration
            if let title = record.title, !title.isEmpty { byTitle[title, default: 0] += record.duration }
        }
        return Stretch(
            id: "\(Int(run.start.timeIntervalSinceReferenceDate))-\(first.bundleID)",
            bundleID: first.bundleID,
            appName: first.appName,
            category: byCategory.max { $0.value < $1.value }?.key ?? first.category,
            context: first.context,
            domain: first.context == nil ? first.domain : nil,
            start: run.start,
            end: run.end,
            active: run.active,
            entries: run.records,
            detours: run.detours.sorted { $0.start < $1.start },
            titles: byTitle.map { Title(text: $0.key, duration: $0.value) }
                .sorted { ($0.duration, $1.text) > ($1.duration, $0.text) }
        )
    }

    // MARK: Filtering and grouping

    /// The items that match a category and a search. A quick-switch row keeps only the
    /// switches that match.
    func filtered(category: ActivityCategory?, search: String) -> [Item] {
        let query = search.trimmingCharacters(in: .whitespaces)
        func matches(_ record: SegmentRecord) -> Bool {
            (category == nil || record.category == category)
                && (query.isEmpty || [record.appName, record.title, record.domain, record.context]
                    .compactMap { $0 }.contains { $0.localizedCaseInsensitiveContains(query) })
        }
        return items.compactMap { item in
            switch item {
            case .stretch(let stretch):
                guard category == nil || stretch.category == category else { return nil }
                return query.isEmpty || stretch.entries.contains(where: matches) ? item : nil
            case .switches(let switches):
                let kept = switches.entries.filter(matches)
                return kept.isEmpty ? nil : .switches(Switches(id: switches.id, entries: kept))
            }
        }
    }

    /// Items grouped by the hour they started in, newest hour and item first.
    static func hours(_ items: [Item], calendar: Calendar = .current) -> [Hour] {
        let grouped = Dictionary(grouping: items) { calendar.dateInterval(of: .hour, for: $0.start)?.start ?? $0.start }
        return grouped.keys.sorted(by: >).map { start in
            Hour(start: start, items: grouped[start, default: []].sorted { $0.start > $1.start })
        }
    }
}
