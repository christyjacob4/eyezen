import Foundation
import Observation
import SwiftData

/// The saved prints, one for each finished day with activity: the collection on the Year page.
@Observable
final class DayPrintStore {
    /// Bumps when prints are saved or deleted, so views redraw.
    private(set) var revision = 0

    @ObservationIgnored private let context: ModelContext
    @ObservationIgnored private var loaded: [Date: DayPrint]?
    @ObservationIgnored var isCollecting = false

    init(context: ModelContext) {
        self.context = context
    }

    /// Every saved print, by the start of its day.
    var all: [Date: DayPrint] {
        if let loaded { return loaded }
        let decoder = JSONDecoder()
        let rows = (try? context.fetch(FetchDescriptor<SavedDayPrint>())) ?? []
        let prints = Dictionary(rows.compactMap { row in
            (try? decoder.decode(DayPrint.self, from: row.data)).map { (row.date, $0) }
        }, uniquingKeysWith: { a, _ in a })
        loaded = prints
        return prints
    }

    func saved(on day: Date, calendar: Calendar = .current) -> DayPrint? {
        all[calendar.startOfDay(for: day)]
    }

    func save(_ prints: [DayPrint]) {
        guard !prints.isEmpty else { return }
        let encoder = JSONEncoder()
        var updated = all
        for dayPrint in prints {
            guard let data = try? encoder.encode(dayPrint) else { continue }
            let date = dayPrint.day
            let existing = try? context.fetch(FetchDescriptor<SavedDayPrint>(predicate: #Predicate { $0.date == date }))
            if let row = existing?.first { row.data = data } else { context.insert(SavedDayPrint(date: date, data: data)) }
            updated[date] = dayPrint
        }
        loaded = updated
        do { try context.save() } catch { print("DayPrintStore: save failed: \(error)") }
        revision += 1
    }

    func deleteAll() {
        try? context.delete(model: SavedDayPrint.self)
        try? context.save()
        loaded = [:]
        revision += 1
    }
}

extension AppModel {
    /// A day's print, drawn from its activity, breaks and rings, or the saved one once the
    /// activity has been purged.
    func dayPrint(for day: Date, calendar: Calendar = .current) -> DayPrint {
        let drawn = drawPrint(for: day, calendar: calendar)
        if !drawn.isCollected, let saved = prints.saved(on: day, calendar: calendar) { return saved }
        return drawn
    }

    /// The day's stretches of focused work, over the same 5-am-to-5-am day as its print, so
    /// the longest is the same number on Today, Activity, Your Year and the share cards. A day
    /// whose only activity is before 5 am, such as today after midnight, uses that.
    func focusRuns(on day: Date, calendar: Calendar = .current) -> [TimeInterval] {
        let records = tracker.records(from: DayPrint.start(of: day, calendar: calendar), to: DayPrint.end(of: day, calendar: calendar))
        let inside = DayPrint.inside(records, day: day, calendar: calendar)
        return DayInsights.focusRuns(inside.isEmpty ? tracker.records(on: day) : inside)
    }

    /// Saves the print of every finished day that still has activity and isn't saved yet, so the
    /// collection keeps it after the history is purged. Yields between days to keep the app responsive.
    func collectDayPrints(calendar: Calendar = .current) async {
        guard !prints.isCollecting, let first = tracker.firstRecordedDate() else { return }
        prints.isCollecting = true
        defer { prints.isCollecting = false }

        let saved = prints.all
        let now = stats.now()
        // Activity before 5 am belongs to the day before.
        var day = calendar.date(byAdding: .day, value: -1, to: calendar.startOfDay(for: first)) ?? first
        var finished: [DayPrint] = []
        while DayPrint.end(of: day, calendar: calendar) <= now {
            if saved[day] == nil {
                let drawn = drawPrint(for: day, calendar: calendar)
                if drawn.isCollected { finished.append(drawn) }
                await Task.yield()
            }
            guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
            day = next
        }
        prints.save(finished)
    }

    private func drawPrint(for day: Date, calendar: Calendar) -> DayPrint {
        let start = DayPrint.start(of: day, calendar: calendar)
        let end = DayPrint.end(of: day, calendar: calendar)
        let next = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: day)) ?? end
        let breaks = (stats.sessions(on: day) + stats.sessions(on: next))
            .filter { $0.type != "focus" && ($0.outcome == "completed" || $0.outcome == "natural") }
            .map(\.startTime)
        let ringsClosed = rings.record(on: day).map { _ in 3 - rings.rings(on: day).openCount }
        return DayPrint.make(day: day, records: tracker.records(from: start, to: end), breaks: breaks,
                             ringsClosed: ringsClosed, calendar: calendar)
    }
}
