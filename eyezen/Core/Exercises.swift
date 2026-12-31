import Foundation

/// How the break screen animates an exercise.
enum GuideStyle: String, Sendable {
    case distance, blink, movement, nearFar, breathe, stretch, hydrate, walk
}

struct Citation: Hashable, Sendable {
    let label: String
    let url: URL
}

struct Exercise: Identifiable, Hashable, Sendable {
    /// No exercise is over in less than this, and so no break is either.
    nonisolated static let shortest: TimeInterval = 30

    enum Focus: String, Sendable { case eyes, body }

    let id: String
    let title: String
    let instruction: String
    let symbol: String
    let guide: GuideStyle
    let focus: Focus
    /// Comfortable length on its own.
    let idealSeconds: TimeInterval
    /// Plain-language "why", honest about the strength of evidence.
    let why: String
    let citations: [Citation]
}

enum ExerciseLibrary {
    static let farFocus = Exercise(
        id: "far-focus",
        title: "Look into the distance",
        instruction: "Find something at least 20 feet (6 m) away and let your eyes rest on it.",
        symbol: "mountain.2",
        guide: .distance,
        focus: .eyes,
        idealSeconds: 30,
        why: "Distance vision relaxes the focusing muscle that works hard during screen time. In a two-week study, 20-20-20 reminders reduced eye-strain and dry-eye symptoms.",
        citations: [
            Citation(label: "Talens-Estarelles et al., Contact Lens & Anterior Eye (2023)",
                     url: URL(string: "https://pubmed.ncbi.nlm.nih.gov/35963776/")!),
        ]
    )

    static let blinkReset = Exercise(
        id: "blink-reset",
        title: "Blink reset",
        instruction: "Close your eyes gently, squeeze for a moment, then open wide. Follow the rhythm.",
        symbol: "eye",
        guide: .blink,
        focus: .eyes,
        idealSeconds: 30,
        why: "We blink less, and less completely, at screens. Blinking exercises reduced incomplete blinks and dry-eye symptoms; 15 close-squeeze-open cycles worked best.",
        citations: [
            Citation(label: "Wolffsohn et al., Contact Lens & Anterior Eye (2025)",
                     url: URL(string: "https://doi.org/10.1016/j.clae.2025.102453")!),
            Citation(label: "Kim et al., Contact Lens & Anterior Eye (2021)",
                     url: URL(string: "https://doi.org/10.1016/j.clae.2020.04.014")!),
        ]
    )

    static let eyeMovements = Exercise(
        id: "eye-movements",
        title: "Follow the dot",
        instruction: "Keep your head still and follow the dot with just your eyes: left, right, up, down.",
        symbol: "arrow.up.and.down.and.arrow.left.and.right",
        guide: .movement,
        focus: .eyes,
        idealSeconds: 30,
        why: "Breaks the fixed stare of screen work and gently moves the muscles around your eyes. It's a relaxation technique; it won't change your prescription.",
        citations: []
    )

    static let nearFar = Exercise(
        id: "near-far",
        title: "Near and far",
        instruction: "Hold up a thumb about 10 in (25 cm) away. Focus on it, then on something far. Switch with the guide.",
        symbol: "scope",
        guide: .nearFar,
        focus: .eyes,
        idealSeconds: 30,
        why: "Switching focus distance exercises accommodation, the eye's ability to refocus, which tires during long periods of close work.",
        citations: []
    )

    static let palming = Exercise(
        id: "palming",
        title: "Palming",
        instruction: "Rub your palms together until warm, cup them over your closed eyes, and breathe slowly.",
        symbol: "hand.raised",
        guide: .breathe,
        focus: .eyes,
        idealSeconds: 30,
        why: "Darkness and warmth for tired eyes, plus slow breathing. Evidence is mostly anecdotal, but it's a calming reset.",
        citations: []
    )

    static let stretch = Exercise(
        id: "stand-stretch",
        title: "Stand and stretch",
        instruction: "Stand up. Roll your shoulders back, reach up tall, then tilt your head gently side to side.",
        symbol: "figure.cooldown",
        guide: .stretch,
        focus: .body,
        idealSeconds: 60,
        why: "Short breaks reliably boost energy and reduce fatigue. Moving your body adds to the effect.",
        citations: [
            Citation(label: "Albulescu et al., PLOS ONE meta-analysis (2022)",
                     url: URL(string: "https://doi.org/10.1371/journal.pone.0272460")!),
        ]
    )

    static let hydrate = Exercise(
        id: "hydrate",
        title: "Grab some water",
        instruction: "Refill your glass and take a few sips. Look out a window on the way if you can.",
        symbol: "drop",
        guide: .hydrate,
        focus: .body,
        idealSeconds: 45,
        why: "A reason to stand up and look further than your screen. Staying hydrated also helps keep eyes comfortable.",
        citations: []
    )

    static let walk = Exercise(
        id: "walk",
        title: "Take a short walk",
        instruction: "Step away from your desk. Daylight and distance are both good for your eyes.",
        symbol: "figure.walk",
        guide: .walk,
        focus: .body,
        idealSeconds: 120,
        why: "Longer breaks help you recover from demanding work more than micro-breaks alone.",
        citations: [
            Citation(label: "Albulescu et al., PLOS ONE meta-analysis (2022)",
                     url: URL(string: "https://doi.org/10.1371/journal.pone.0272460")!),
        ]
    )

    static let all: [Exercise] = [farFocus, blinkReset, eyeMovements, nearFar, palming, stretch, hydrate, walk]
    static let eyeExercises = all.filter { $0.focus == .eyes }
    static let bodyExercises = all.filter { $0.focus == .body }

    static func exercise(id: String) -> Exercise? { all.first { $0.id == id } }
}

/// One step of a break routine.
struct BreakStep: Identifiable, Hashable, Sendable {
    let exercise: Exercise
    let start: TimeInterval
    let duration: TimeInterval
    var id: String { "\(exercise.id)@\(Int(start))" }
    var end: TimeInterval { start + duration }
}

struct BreakPlan: Equatable, Sendable {
    let kind: BreakKind
    let duration: TimeInterval
    let steps: [BreakStep]

    func step(at elapsed: TimeInterval) -> (index: Int, step: BreakStep)? {
        guard !steps.isEmpty else { return nil }
        let index = steps.lastIndex { elapsed >= $0.start } ?? 0
        return (index, steps[index])
    }
}

/// Builds a routine that fits the break length.
enum BreakPlanner {
    /// - Parameter rotation: a counter that changes each break so routines vary.
    static func plan(
        kind: BreakKind,
        duration: TimeInterval,
        rotation: Int,
        guided: Bool = true,
        disabled: Set<String> = []
    ) -> BreakPlan {
        guard guided else {
            return BreakPlan(kind: kind, duration: duration,
                             steps: [BreakStep(exercise: ExerciseLibrary.farFocus, start: 0, duration: duration)])
        }

        var eyes = ExerciseLibrary.eyeExercises.filter { !disabled.contains($0.id) }
        if eyes.isEmpty { eyes = [ExerciseLibrary.farFocus] }
        let body = ExerciseLibrary.bodyExercises.filter { !disabled.contains($0.id) }

        // Far focus is the core of eye care: it anchors every other short break.
        let others = eyes.filter { $0.id != ExerciseLibrary.farFocus.id }
        let farEnabled = eyes.contains(ExerciseLibrary.farFocus)
        func eyeExercise(_ offset: Int) -> Exercise {
            let n = rotation + offset
            if farEnabled, others.isEmpty || n % 2 == 0 { return ExerciseLibrary.farFocus }
            let pool = others.isEmpty ? eyes : others
            return pool[((n / (farEnabled ? 2 : 1)) % pool.count + pool.count) % pool.count]
        }

        var picks: [Exercise] = []
        var budget = duration

        if kind == .long || duration >= 180 {
            // Long break: far focus, one rotating eye exercise, then body movement filling the rest.
            var eyePicks: [Exercise] = farEnabled ? [ExerciseLibrary.farFocus] : []
            if !others.isEmpty { eyePicks.append(others[(rotation % others.count + others.count) % others.count]) }
            for e in eyePicks where budget >= Exercise.shortest {
                picks.append(e)
                budget -= e.idealSeconds
            }
            for e in body where budget >= Exercise.shortest {
                picks.append(e)
                budget -= e.idealSeconds
            }
        } else {
            var offset = 0
            repeat {
                let e = eyeExercise(offset)
                offset += 1
                if picks.contains(e) { continue }
                if picks.isEmpty || budget >= Exercise.shortest {
                    picks.append(e)
                    budget -= e.idealSeconds
                }
            } while budget >= Exercise.shortest && offset < eyes.count * 2
        }

        return BreakPlan(kind: kind, duration: duration, steps: fit(picks, into: duration))
    }

    /// Lays out exercises back to back so they exactly fill `duration`. Whatever is left once each has its
    /// shortest goes to the ones that like to be longer, or to all of them alike.
    static func fit(_ exercises: [Exercise], into duration: TimeInterval) -> [BreakStep] {
        guard !exercises.isEmpty, duration > 0 else { return [] }
        let ideal = exercises.reduce(0) { $0 + $1.idealSeconds }
        let shortest = min(Exercise.shortest, duration / Double(exercises.count))
        let spare = duration - shortest * Double(exercises.count), wanted = ideal - shortest * Double(exercises.count)
        var steps: [BreakStep] = []
        var cursor: TimeInterval = 0
        for (i, e) in exercises.enumerated() {
            let share = duration >= ideal ? e.idealSeconds * duration / ideal : shortest + (e.idealSeconds - shortest) * spare / wanted
            let length = i == exercises.count - 1 ? duration - cursor : share.rounded()
            steps.append(BreakStep(exercise: e, start: cursor, duration: max(1, length)))
            cursor += length
        }
        return steps
    }
}
