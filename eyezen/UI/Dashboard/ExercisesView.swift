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
            group("For your body · long breaks", ExerciseLibrary.bodyExercises)
        }
    }

    private var evidenceNote: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "text.book.closed")
                .font(.system(size: 14))
                .foregroundStyle(Theme.accent)
            VStack(alignment: .leading, spacing: 4) {
                Text("What the research says")
                    .font(.system(size: 12.5, weight: .semibold))
                Text("Regular breaks and blinking exercises have modest but real evidence for easing eye strain and dry eye. 20-second breaks alone may not be enough, which is why Eyezen adds a longer rest every hour. Eye-movement drills and palming are relaxation techniques; they won't change your prescription. If symptoms persist, see an optometrist.")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .card(padding: 16)
    }

    private func group(_ title: String, _ exercises: [Exercise]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.system(size: 13, weight: .semibold)).padding(.top, 6)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 300), spacing: 12)], spacing: 12) {
                ForEach(exercises) { exercise in
                    ExerciseCard(exercise: exercise)
                }
            }
        }
    }
}

private struct ExerciseCard: View {
    let exercise: Exercise

    @Environment(AppModel.self) private var model
    @State private var hovering = false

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
                Image(systemName: exercise.symbol)
                    .font(.system(size: 22, weight: .light))
                    .foregroundStyle(Theme.accent)
                    .frame(width: 52, height: 52)
                    .background(Theme.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .symbolEffect(.bounce, value: hovering)

                Spacer()
                Toggle("Include in breaks", isOn: included)
                    .toggleStyle(.switch)
                    .controlSize(.mini)
                    .labelsHidden()
                    .help("Include in breaks")
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline) {
                    Text(exercise.title).font(.system(size: 14, weight: .semibold))
                    Spacer()
                    Text(Format.duration(exercise.idealSeconds))
                        .font(.system(size: 11)).foregroundStyle(.secondary).monospacedDigit()
                }
                Text(exercise.instruction)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Text(exercise.why)
                .font(.system(size: 11))
                .foregroundStyle(.tertiary)
                .fixedSize(horizontal: false, vertical: true)

            ForEach(exercise.citations, id: \.self) { citation in
                Link(destination: citation.url) {
                    Label(citation.label, systemImage: "arrow.up.right.square")
                        .font(.system(size: 10.5))
                }
            }

            Spacer(minLength: 0)

            Button {
                model.practice(exercise)
            } label: {
                Label("Try now", systemImage: "play.fill").frame(maxWidth: .infinity)
            }
            .buttonStyle(.glass)
            .controlSize(.regular)
        }
        .card(padding: 16)
        .frame(maxHeight: .infinity, alignment: .top)
        .onHover { hovering = $0 }
    }
}
