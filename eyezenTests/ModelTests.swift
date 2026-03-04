import Testing
import Foundation
import SwiftData
@testable import eyezen

@Suite("SwiftData Model Tests", .serialized)
struct ModelTests {

    private func makeContext() -> ModelContext {
        let context = ModelContext(SharedModelContainer.shared)
        context.autosaveEnabled = false
        return context
    }

    // MARK: - Session Tests

    @Test("Session initializes with correct defaults")
    func sessionDefaults() throws {
        let context = makeContext()
        let session = Session(type: "focus")
        context.insert(session)

        #expect(session.type == "focus")
        #expect(session.outcome == "completed")
        #expect(session.snoozesUsed == 0)
        #expect(session.endTime == nil)
    }

    @Test("Session duration computes correctly when endTime is set")
    func sessionDurationWithEndTime() throws {
        let context = makeContext()
        let start = Date()
        let session = Session(startTime: start, endTime: start.addingTimeInterval(300), type: "focus")
        context.insert(session)

        #expect(session.duration == 300)
    }

    @Test("Session duration uses current time when endTime is nil")
    func sessionDurationWithoutEndTime() throws {
        let context = makeContext()
        let start = Date().addingTimeInterval(-60)
        let session = Session(startTime: start, type: "focus")
        context.insert(session)

        #expect(session.duration >= 59 && session.duration <= 62)
    }

    @Test("Session hourOfDay returns correct hour")
    func sessionHourOfDay() throws {
        let context = makeContext()
        let components = DateComponents(year: 2025, month: 6, day: 15, hour: 14, minute: 30)
        let date = Calendar.current.date(from: components)!
        let session = Session(startTime: date, type: "focus")
        context.insert(session)

        #expect(session.hourOfDay == 14)
    }

    @Test("Session supports all type and outcome values")
    func sessionTypesAndOutcomes() throws {
        let context = makeContext()
        let s1 = Session(type: "focus", outcome: "completed")
        let s2 = Session(type: "break", outcome: "skipped")
        let s3 = Session(type: "micro_break", outcome: "interrupted")
        context.insert(s1)
        context.insert(s2)
        context.insert(s3)

        #expect(s1.type == "focus")
        #expect(s2.type == "break")
        #expect(s3.type == "micro_break")
        #expect(s1.outcome == "completed")
        #expect(s2.outcome == "skipped")
        #expect(s3.outcome == "interrupted")
    }

    // MARK: - Pause Tests

    @Test("Pause initializes with correct defaults")
    func pauseDefaults() throws {
        let context = makeContext()
        let pause = Pause(reason: "manual")
        context.insert(pause)

        #expect(pause.reason == "manual")
        #expect(pause.endTime == nil)
        #expect(pause.session == nil)
    }

    @Test("Pause duration computes correctly when finalized")
    func pauseDurationFinalized() throws {
        let context = makeContext()
        let start = Date()
        let pause = Pause(startTime: start, endTime: start.addingTimeInterval(120), reason: "meeting")
        context.insert(pause)

        #expect(pause.duration == 120)
    }

    @Test("Pause links to session correctly")
    func pauseSessionRelationship() throws {
        let context = makeContext()
        let session = Session(type: "focus")
        context.insert(session)
        let pause = Pause(reason: "idle", session: session)
        context.insert(pause)

        #expect(pause.session === session)
    }

    // MARK: - DailySnapshot Tests

    @Test("DailySnapshot initializes with correct defaults")
    func snapshotDefaults() throws {
        let context = makeContext()
        let date = Date.distantPast
        let snapshot = DailySnapshot(date: date)
        context.insert(snapshot)

        #expect(snapshot.breaksCompleted == 0)
        #expect(snapshot.breaksSkipped == 0)
        #expect(snapshot.totalBreakTime == 0)
        #expect(snapshot.totalFocusTime == 0)
        #expect(snapshot.longestFocusStreak == 0)
        #expect(snapshot.averageWorkInterval == 0)
        #expect(snapshot.goalTarget == 8)
    }

    @Test("DailySnapshot can be mutated")
    func snapshotMutation() throws {
        let context = makeContext()
        let date = Date(timeIntervalSince1970: 100000)
        let snapshot = DailySnapshot(date: date, breaksCompleted: 3, totalFocusTime: 1800)
        context.insert(snapshot)

        snapshot.breaksCompleted = 5
        snapshot.longestFocusStreak = 3600

        #expect(snapshot.breaksCompleted == 5)
        #expect(snapshot.longestFocusStreak == 3600)
        #expect(snapshot.totalFocusTime == 1800)
    }
}
