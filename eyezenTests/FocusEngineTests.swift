import Foundation
import Testing
@testable import eyezen

/// A controllable clock and an event log around a `FocusEngine`.
@MainActor
private final class Harness {
    var now = Date(timeIntervalSinceReferenceDate: 800_000_000)
    var events: [EngineEvent] = []
    var config = TimerConfig(focus: 20 * 60, shortBreak: 20, longBreak: 5 * 60, longBreakEvery: 3)
    var settings = EngineSettings(snoozeSeconds: 5 * 60, snoozeLimit: 2, warningSeconds: 30, postCallGrace: 60)
    lazy var engine: FocusEngine = {
        let engine = FocusEngine(config: { [unowned self] in config },
                                 settings: { [unowned self] in settings },
                                 now: { [unowned self] in now })
        engine.onEvent = { [unowned self] in events.append($0) }
        return engine
    }()

    func advance(_ seconds: TimeInterval) {
        now += seconds
        engine.tick()
    }

    /// Advances in one-second ticks, like the real ticker.
    func run(_ seconds: Int) {
        for _ in 0..<seconds { advance(1) }
    }

    var breakStarts: [BreakKind] {
        events.compactMap { if case .breakStarted(let kind, _) = $0 { kind } else { nil } }
    }
}

@MainActor
@Suite("Focus engine")
struct FocusEngineTests {
    @Test func startsFocusWithFullDuration() {
        let h = Harness()
        h.engine.start()
        #expect(h.engine.phase == .focus)
        #expect(h.engine.remaining == 20 * 60)
        #expect(h.events == [.focusStarted])
    }

    @Test func focusEndsInShortBreakThenResumesFocus() {
        let h = Harness()
        h.engine.start()
        h.advance(20 * 60)
        #expect(h.engine.phase == .rest(.short))
        #expect(h.engine.remaining == 20)

        h.advance(20)
        #expect(h.engine.phase == .focus)
        #expect(h.engine.focusCyclesSinceLongBreak == 1)
        #expect(h.events.contains { if case .breakEnded(.short, .completed, _, _) = $0 { true } else { false } })
    }

    @Test func everyThirdBreakIsLong() {
        let h = Harness()
        h.engine.start()
        for _ in 0..<3 {
            h.advance(20 * 60)
            h.advance(h.engine.remaining)
        }
        #expect(h.breakStarts == [.short, .short, .long])
        #expect(h.engine.focusCyclesSinceLongBreak == 0)
    }

    @Test func noLongBreaksWhenDisabled() {
        let h = Harness()
        h.config.longBreak = nil
        h.engine.start()
        for _ in 0..<4 {
            h.advance(20 * 60)
            h.advance(h.engine.remaining)
        }
        #expect(h.breakStarts == [.short, .short, .short, .short])
    }

    @Test func manualPauseFreezesCountdownAndFocusTime() {
        let h = Harness()
        h.engine.start()
        h.advance(60)
        h.engine.pause(.manual)
        h.advance(600)
        #expect(h.engine.isPaused)
        #expect(h.engine.remaining == 19 * 60)
        #expect(h.engine.focusedSeconds == 60)

        h.engine.resume(.manual)
        h.advance(30)
        #expect(h.engine.remaining == 19 * 60 - 30)
        #expect(h.engine.focusedSeconds == 90)
    }

    @Test func idlePauseRewindsToWhenInputStopped() {
        let h = Harness()
        h.engine.start()
        h.advance(300)
        // Idle detected 3 minutes after the last input.
        h.engine.pause(.idle, since: h.now.addingTimeInterval(-180))
        #expect(h.engine.remaining == 20 * 60 - 120)
        #expect(h.engine.focusedSeconds == 120)
    }

    @Test func longAbsenceCountsAsNaturalBreak() {
        let h = Harness()
        h.engine.start()
        h.advance(600)
        h.engine.pause(.away)
        h.advance(120)
        h.engine.resume(.away)

        #expect(h.events.contains { if case .naturalBreak = $0 { true } else { false } })
        #expect(h.engine.phase == .focus)
        #expect(h.engine.remaining == 20 * 60)
        #expect(h.engine.focusCyclesSinceLongBreak == 1)
    }

    @Test func shortAbsenceResumesWhereYouLeftOff() {
        let h = Harness()
        h.config.shortBreak = 5 * 60
        h.engine.start()
        h.advance(600)
        h.engine.pause(.idle)
        h.advance(60)
        h.engine.resume(.idle)
        #expect(!h.events.contains { if case .naturalBreak = $0 { true } else { false } })
        #expect(h.engine.remaining == 10 * 60)
    }

    @Test func callEndingRightBeforeBreakGetsGracePeriod() {
        let h = Harness()
        h.engine.start()
        h.advance(20 * 60 - 10)
        h.engine.pause(.call)
        h.advance(900)
        h.engine.resume(.call)
        #expect(h.engine.remaining == 60)
        #expect(h.engine.phase == .focus)
    }

    @Test func briefIdleDuringALongCallIsNotANaturalBreak() {
        let h = Harness()
        h.engine.start()
        h.advance(20 * 60 - 30)
        h.engine.pause(.call)
        h.advance(60)
        h.engine.pause(.idle)
        h.advance(10)
        h.engine.resume(.idle) // a 10 s absence, inside the call
        h.advance(45 * 60)
        h.engine.resume(.call)

        #expect(!h.events.contains { if case .naturalBreak = $0 { true } else { false } })
        #expect(h.engine.remaining == 60) // post-call grace still applies
        #expect(h.engine.focusCyclesSinceLongBreak == 0)
    }

    @Test func naturalBreakReportsTimeAwayNotTimePaused() {
        let h = Harness()
        h.engine.start()
        h.advance(300)
        h.engine.pause(.manual)
        h.advance(600)
        h.engine.pause(.away)
        h.advance(90)
        h.engine.resume(.away)
        h.engine.resume(.manual)
        let away = h.events.compactMap { if case .naturalBreak(let a) = $0 { a } else { nil } }
        #expect(away == [90])
    }

    @Test func lockingDuringABreakCountsOnlyOnce() {
        let h = Harness()
        h.engine.start()
        h.advance(20 * 60)
        #expect(h.engine.isOnBreak)
        h.engine.pause(.away)
        h.advance(600) // break completes while the screen is locked
        #expect(h.engine.isPaused)
        h.engine.resume(.away)

        #expect(!h.events.contains { if case .naturalBreak = $0 { true } else { false } })
        #expect(h.engine.remaining == 20 * 60)
        #expect(h.engine.focusCyclesSinceLongBreak == 1)
    }

    @Test func sleepingThroughABreakCapsRestedTime() {
        let h = Harness()
        h.engine.start()
        h.engine.startBreak()
        h.advance(3 * 3600)
        let rested = h.events.compactMap { if case .breakEnded(_, _, let r, _) = $0 { r } else { nil } }
        #expect(rested == [20])
    }

    @Test func overlappingPauseReasonsResumeOnlyWhenAllClear() {
        let h = Harness()
        h.engine.start()
        h.engine.pause(.call)
        h.engine.pause(.manual)
        h.engine.resume(.call)
        #expect(h.engine.isPaused)
        h.engine.resume(.manual)
        #expect(!h.engine.isPaused)
    }

    @Test func snoozeDuringFocusExtendsAndIsLimited() {
        let h = Harness()
        h.engine.start()
        h.engine.snooze()
        h.engine.snooze()
        h.engine.snooze() // over the limit; ignored
        #expect(h.engine.remaining == 30 * 60)
        #expect(h.engine.snoozesLeft == 0)
    }

    @Test func snoozingALongBreakBringsItBackAfterTheSnooze() {
        let h = Harness()
        h.config.longBreakEvery = 1
        h.engine.start()
        h.advance(20 * 60)
        #expect(h.engine.phase == .rest(.long))

        h.engine.snooze()
        #expect(h.engine.phase == .focus)
        #expect(h.engine.remaining == 5 * 60)
        #expect(h.engine.upcomingBreak == .long)

        h.advance(5 * 60)
        #expect(h.engine.phase == .rest(.long))
    }

    @Test func skippingResetsSnoozesAndCountsTheCycle() {
        let h = Harness()
        h.engine.start()
        h.engine.snooze()
        h.advance(h.engine.remaining)
        h.engine.skipBreak()
        #expect(h.engine.snoozesLeft == 2)
        #expect(h.engine.focusCyclesSinceLongBreak == 1)
        #expect(h.events.contains { if case .breakEnded(.short, .skipped, _, _) = $0 { true } else { false } })
    }

    @Test func preBreakWarningFiresOnce() {
        let h = Harness()
        h.engine.start()
        h.run(20 * 60 - 25)
        let warnings = h.events.filter { if case .preBreakWarning = $0 { true } else { false } }
        #expect(warnings.count == 1)
        if case .preBreakWarning(let seconds) = warnings.first { #expect(seconds == 30) }
    }

    @Test func startingABreakEarlyRecordsFocusSoFar() {
        let h = Harness()
        h.engine.start()
        h.advance(300)
        h.engine.startBreak()
        let focused = h.events.compactMap { if case .focusEnded(let f, _, _) = $0 { f } else { nil } }
        #expect(focused == [300])
        #expect(h.engine.phase == .rest(.short))
    }

    @Test func reconfigureKeepsElapsedTime() {
        let h = Harness()
        h.engine.start()
        h.advance(5 * 60)
        h.config.focus = 30 * 60
        h.engine.reconfigure()
        #expect(h.engine.remaining == 25 * 60)
        #expect(h.engine.phaseDuration == 30 * 60)
    }

    @Test func focusStartsPausedWhenAReasonIsActive() {
        let h = Harness()
        h.engine.pause(.call)
        h.engine.start()
        #expect(h.engine.isPaused)
        #expect(h.engine.remaining == 20 * 60)
    }

    @Test func stoppingEmitsFocusEndedAndGoesIdle() {
        let h = Harness()
        h.engine.start()
        h.advance(42)
        h.engine.stop()
        #expect(h.engine.phase == .idle)
        #expect(h.events.contains(.focusEnded(focused: 42, startedAt: h.now.addingTimeInterval(-42), endedAt: h.now)))
        #expect(h.events.last == .stopped)
    }
}
