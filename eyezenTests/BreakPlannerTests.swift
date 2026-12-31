import Foundation
import Testing
@testable import eyezen

@Suite("Break planner")
struct BreakPlannerTests {
    private func assertContiguous(_ plan: BreakPlan) {
        var cursor: TimeInterval = 0
        for step in plan.steps {
            #expect(step.start == cursor)
            cursor = step.end
        }
        #expect(cursor == plan.duration)
    }

    @Test func thirtySecondBreakIsOneEyeExercise() {
        for rotation in 0..<10 {
            let plan = BreakPlanner.plan(kind: .short, duration: 30, rotation: rotation)
            #expect(plan.steps.count == 1)
            #expect(plan.steps[0].exercise.focus == .eyes)
            assertContiguous(plan)
        }
    }

    @Test func farFocusAnchorsEveryOtherShortBreak() {
        let ids = (0..<6).map { BreakPlanner.plan(kind: .short, duration: 30, rotation: $0).steps[0].exercise.id }
        #expect(ids.enumerated().filter { $0.offset % 2 == 0 }.allSatisfy { $0.element == "far-focus" })
        #expect(Set(ids.enumerated().filter { $0.offset % 2 == 1 }.map(\.element)).count > 1)
    }

    @Test func longBreakAddsBodyMovementAndFillsTheTime() {
        let plan = BreakPlanner.plan(kind: .long, duration: 300, rotation: 3)
        #expect(plan.steps.contains { $0.exercise.focus == .eyes })
        #expect(plan.steps.contains { $0.exercise.focus == .body })
        #expect(Set(plan.steps.map(\.exercise.id)).count == plan.steps.count)
        assertContiguous(plan)
    }

    @Test func minuteLongBreakUsesSeveralEyeExercises() {
        let plan = BreakPlanner.plan(kind: .short, duration: 60, rotation: 1)
        #expect(plan.steps.count >= 2)
        #expect(plan.steps.allSatisfy { $0.exercise.focus == .eyes })
        assertContiguous(plan)
    }

    @Test func respectsDisabledExercises() {
        let disabled: Set<String> = ["far-focus", "blink-reset", "palming"]
        for rotation in 0..<8 {
            let plan = BreakPlanner.plan(kind: .short, duration: 45, rotation: rotation, disabled: disabled)
            #expect(plan.steps.allSatisfy { !disabled.contains($0.exercise.id) })
        }
    }

    @Test func fallsBackToFarFocusWhenEveryEyeExerciseIsDisabled() {
        let disabled = Set(ExerciseLibrary.eyeExercises.map(\.id))
        let plan = BreakPlanner.plan(kind: .short, duration: 30, rotation: 0, disabled: disabled)
        #expect(plan.steps.map(\.exercise.id) == ["far-focus"])
    }

    @Test func unguidedBreakIsASingleRestStep() {
        let plan = BreakPlanner.plan(kind: .long, duration: 300, rotation: 0, guided: false)
        #expect(plan.steps.count == 1)
        #expect(plan.steps[0].duration == 300)
    }

    @Test func stepLookupFollowsElapsedTime() {
        let plan = BreakPlanner.plan(kind: .long, duration: 300, rotation: 0)
        #expect(plan.step(at: 0)?.index == 0)
        let last = plan.steps.count - 1
        #expect(plan.step(at: 299)?.index == last)
        #expect(plan.step(at: plan.steps[1].start)?.index == 1)
    }

    @Test func everyExerciseHasHonestCopy() {
        for exercise in ExerciseLibrary.all {
            #expect(!exercise.why.isEmpty)
            #expect(exercise.idealSeconds >= 30)
        }
    }

    /// Whatever the break's length, the routine and what's turned off.
    @Test func noExerciseIsShorterThanThirtySeconds() {
        let choices: [Set<String>] = [[], ["far-focus"], ["stand-stretch", "hydrate"], ["walk"], Set(ExerciseLibrary.eyeExercises.map(\.id))]
        var wrong: [String] = []
        for duration in stride(from: 30.0, through: 1800, by: 10) {
            for rotation in 0..<8 {
                for (kind, disabled) in choices.flatMap({ off in [(BreakKind.short, off), (.long, off)] }) {
                    let plan = BreakPlanner.plan(kind: kind, duration: duration, rotation: rotation, disabled: disabled)
                    let lengths = plan.steps.map(\.duration)
                    if lengths.contains(where: { $0 < 30 }) || lengths.reduce(0, +) != duration { wrong.append("\(kind) of \(duration) s: \(lengths)") }
                }
            }
        }
        #expect(wrong == [])
    }

    @Test func everyRhythmRestsForAtLeastThirtySeconds() {
        #expect(TimerConfig.preset(.eyeCare) == TimerConfig(focus: 1200, shortBreak: 30, longBreak: 300, longBreakEvery: 3))
        let prefs = Preferences(defaults: UserDefaults(suiteName: "eyezen.tests.\(UUID().uuidString)")!)
        prefs.mode = .custom
        prefs.customBreakSeconds = 10 // Chosen when that was allowed.
        #expect(prefs.timerConfig.shortBreak == 30)
    }
}
