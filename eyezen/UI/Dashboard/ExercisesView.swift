import SwiftUI

struct ExercisesView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        DashboardPage(
            title: "Exercises",
            subtitle: "Short, research-informed routines Eyezen guides you through during breaks. Try any of them now."
        ) {
            evidenceNote
            group("For your eyes", ExerciseLibrary.eyeExercises)
            group("For the rest of you, in long breaks", ExerciseLibrary.bodyExercises)
        }
    }

    private var evidenceNote: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                Text("What the research says")
                    .title(17)
                Text("Regular breaks and blinking exercises have modest but real evidence for easing eye strain and dry eye. 20-second breaks alone may not be enough, which is why Eyezen adds a longer rest every hour. Eye-movement drills and palming are relaxation techniques; they won't change your prescription. If symptoms persist, see an optometrist.")
                    .font(.system(size: 12.5))
                    .lineSpacing(2)
                    .foregroundStyle(.soft)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .card(padding: 18)
    }

    private func group(_ title: String, _ exercises: [Exercise]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).title(24).padding(.top, 10)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 300), spacing: 12)], spacing: 12) {
                ForEach(Array(exercises.enumerated()), id: \.element.id) { index, exercise in
                    ExerciseCard(exercise: exercise, paint: [Paint.sky, Paint.leaf, Paint.pale, Paint.sun][index % 4],
                                 inks: index % 4 == 1 ? .onLeaf : .onLight)
                }
            }
        }
    }
}

private struct ExerciseCard: View {
    let exercise: Exercise
    let paint: Color
    let inks: CalmInks

    @Environment(AppModel.self) private var model
    @State private var hovering = false
    @State private var began = Date.now

    private var included: Binding<Bool> {
        Binding(
            get: { !model.prefs.disabledExercises.contains(exercise.id) },
            set: { on in
                if on { model.prefs.disabledExercises.remove(exercise.id) } else { model.prefs.disabledExercises.insert(exercise.id) }
            }
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                // The break screen's calm guide, holding still until the pointer's on it.
                TimelineView(.animation(minimumInterval: 1 / 12, paused: !hovering)) { timeline in
                    ExerciseGuideView(style: exercise.guide, elapsed: hovering ? timeline.date.timeIntervalSince(began) : nil, inks: inks)
                }
                .frame(width: 118, height: 92)

                Spacer()
                Toggle("Include in breaks", isOn: included)
                    .toggleStyle(.switch)
                    .controlSize(.mini)
                    .tint(Paint.ink)
                    .labelsHidden()
                    .help("Include in breaks")
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline) {
                    Text(exercise.title).title(22)
                    Spacer()
                    Text(Format.duration(exercise.idealSeconds))
                        .font(.system(size: 12)).foregroundStyle(.soft).monospacedDigit()
                }
                Text(exercise.instruction)
                    .font(.system(size: 13))
                    .fixedSize(horizontal: false, vertical: true)
            }

            Text(exercise.why)
                .font(.system(size: 12))
                .foregroundStyle(.soft)
                .fixedSize(horizontal: false, vertical: true)

            ForEach(exercise.citations, id: \.self) { citation in
                Link(destination: citation.url) {
                    Text(citation.label)
                        .font(.system(size: 11.5))
                        .underline()
                        .foregroundStyle(Paint.ink)
                }
            }

            Spacer(minLength: 0)

            Button {
                model.practice(exercise)
            } label: {
                Text("Try now")
            }
            .buttonStyle(FlatButtonStyle(kind: .ink, height: 34, fills: true))
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .block(paint, padding: 16)
        .onHover { over in
            if over { began = .now }
            hovering = over
        }
    }
}

private extension CalmInks {
    /// The deep green accent would vanish on leaf, so the figure goes dark and the accent cream.
    static let onLeaf = CalmInks(ink: Ink.ink, soft: 0x0F6A38, faint: 0x1E9A55, accent: Ink.cream)
}
