import AppKit
import SwiftUI
import UniformTypeIdentifiers

/// The pictures an award can be shared as: a story-sized card for the award, and a post with
/// the rings of the day it was earned. Each is drawn at a small size and rendered at 1080
/// pixels wide.
enum AwardShareLayout: String, CaseIterable, Identifiable {
    case story, post
    var id: String { rawValue }
    var title: String { self == .story ? "Story" : "Post" }
    /// The design size; `pixelWidth` is what it renders at.
    var size: CGSize { self == .story ? CGSize(width: 405, height: 720) : CGSize(width: 432, height: 540) }
    var pixelWidth: CGFloat { 1080 }
}

/// What a shared award shows besides the medal.
struct AwardShareNumbers {
    /// The last seven days: breaks taken, time focused and the share of breaks rested for.
    var breaks: Int
    var focus: TimeInterval
    var eyeScore: Int?
    /// The day it was earned, for the post.
    var day: RingDay
    var goals: RingGoals
    /// Times the award has been earned, shown on the medal and after its name.
    var count = 1

    @MainActor
    static func make(_ progress: AwardProgress, rings: RingsModel) -> AwardShareNumbers {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        let weekAgo = calendar.date(byAdding: .day, value: -6, to: today) ?? today
        let week = rings.days.filter { $0.date >= weekAgo && $0.date <= today }
        let rested = week.reduce(0) { $0 + $1.rested }
        let skipped = week.reduce(0) { $0 + $1.skipped }
        let earnedDay = progress.lastEarnedOn ?? progress.earnedOn ?? today
        return AwardShareNumbers(
            breaks: rested,
            focus: week.reduce(0) { $0 + $1.focus },
            eyeScore: rested + skipped > 0 ? Int((Double(rested) / Double(rested + skipped) * 100).rounded()) : nil,
            day: rings.record(on: earnedDay) ?? RingDay(date: calendar.startOfDay(for: earnedDay)),
            goals: rings.goals,
            count: max(1, progress.count)
        )
    }
}

/// The story: the award's medal under open sky, what it's for, the week's numbers, and grass.
struct AwardStoryView: View {
    let award: Award
    let numbers: AwardShareNumbers

    var body: some View {
        ZStack(alignment: .bottom) {
            Paint.sky
            Meadow(inks: .day, pitch: 7.5, fade: 22).frame(height: 190)
            VStack(spacing: 0) {
                PremiumMedal(award: award, count: 0, reservesCountSpace: false)
                    .frame(width: 250, height: 250)
                Text(numbers.count > 1 ? "\(award.title) ×\(numbers.count)" : award.title)
                    .title(50)
                    .multilineTextAlignment(.center)
                    .padding(.top, 34)
                Text(award.description)
                    .font(.system(size: 15.5))
                    .foregroundStyle(.soft)
                    .multilineTextAlignment(.center)
                    .lineSpacing(3)
                    .frame(maxWidth: 290)
                    .padding(.top, 10)
                HStack(spacing: 8) {
                    stat("\(numbers.breaks)", "breaks")
                    stat(Self.hours(numbers.focus), "focused")
                    stat(numbers.eyeScore.map(String.init) ?? "–", "eye score")
                }
                .padding(.top, 30)
                Spacer(minLength: 0)
                HStack(spacing: 9) {
                    EyezenMark(color: Paint.cream).frame(width: 22, height: 22)
                    Text("Eyezen").title(19)
                    Spacer()
                    Text("eyezen.dev").font(.system(size: 13))
                }
                .foregroundStyle(Paint.cream)
                .padding(.horizontal, 16)
                .frame(height: 46)
                .background(Paint.ink, in: RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
            }
            .padding(.top, 62)
            .padding(.horizontal, 30)
            .padding(.bottom, 30)
        }
        .onPaint()
        .frame(width: 405, height: 720)
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(value).title(32).monospacedDigit()
            Text(label).font(.system(size: 13)).foregroundStyle(.soft)
        }
        .frame(maxWidth: .infinity)
    }

    /// "26h" for a week of focus; "45m" under an hour.
    static func hours(_ seconds: TimeInterval) -> String {
        seconds >= 3600 ? "\(Int((seconds / 3600).rounded()))h" : Format.duration(seconds)
    }
}

/// The post: the day's rings, big, with each ring's number.
struct AwardPostView: View {
    let award: Award
    let numbers: AwardShareNumbers

    var body: some View {
        let day = numbers.day
        let goals = numbers.goals
        VStack(spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text(award.title).title(22)
                Spacer()
                Text(day.date.formatted(.dateTime.weekday(.wide).day().month(.wide)))
                    .font(.system(size: 13))
                    .foregroundStyle(.soft)
            }
            Spacer(minLength: 0)
            RingsView(rings: day.rings(goals), lineWidth: 19)
                .frame(width: 270, height: 270)
            Spacer(minLength: 0)
            HStack(alignment: .top, spacing: 8) {
                stat("Focus", RingPalette.focusText(.dark), Format.duration(day.focus))
                stat("Rest", RingPalette.restText(.dark), day.rested == 1 ? "1 break" : "\(day.rested) breaks")
                stat("Eyes", RingPalette.eyesText(.dark), day.eyeExercises == 1 ? "1 exercise" : "\(day.eyeExercises) exercises")
            }
            HStack(spacing: 9) {
                EyezenMark(color: Paint.cream).frame(width: 20, height: 20)
                Text("Eyezen").title(18)
                Spacer()
                Text("eyezen.dev").font(.system(size: 13)).foregroundStyle(.soft)
            }
            .padding(.top, 22)
        }
        .padding(34)
        .frame(width: 432, height: 540)
        .onDisplay()
        .background(Paint.ink)
    }

    private func stat(_ label: String, _ color: Color, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).font(.system(size: 13, weight: .medium)).foregroundStyle(color)
            Text(value).title(23).lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// The Eyezen mark on the share images: lines that loosen into dots, drawn as `website/lib/mark.ts`
/// draws it. Five rows, as it's only ever this small here.
struct EyezenMark: View {
    let color: Color
    private let rows = 5

    var body: some View {
        Canvas { context, size in
            let scale = min(size.width, size.height) / 100
            context.translateBy(x: (size.width - 100 * scale) / 2, y: (size.height - 100 * scale) / 2)
            context.scaleBy(x: scale, y: scale)
            let radius = 50.0
            let pitch = radius * 2 / Double(rows)
            let dot = pitch * 0.36
            for row in 0..<rows {
                let y = (Double(row) + 0.5) * pitch
                let half = (radius * radius - (y - radius) * (y - radius)).squareRoot()
                // Where this line lets go of its end.
                let go = radius - radius * 0.12 + sin(Double(row) * 1.9) * radius * 0.1
                let from = radius - half + dot
                let to = min(go, radius + half - dot)
                if to > from {
                    var line = Path()
                    line.move(to: CGPoint(x: from, y: y))
                    line.addLine(to: CGPoint(x: to, y: y))
                    context.stroke(line, with: .color(color), style: StrokeStyle(lineWidth: dot * 2, lineCap: .round))
                }
                var x = to > from ? to + pitch : from
                while x < radius + half - dot * 0.3 {
                    let r = dot * (1.18 - 0.86 * min(1, max(0, (x - go) / (radius * 1.15))))
                    context.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)), with: .color(color))
                    x += pitch
                }
            }
        }
    }
}

enum AwardShareRenderer {
    @MainActor
    static func image(_ award: Award, numbers: AwardShareNumbers, layout: AwardShareLayout) -> NSImage? {
        let content: AnyView = layout == .story
            ? AnyView(AwardStoryView(award: award, numbers: numbers))
            : AnyView(AwardPostView(award: award, numbers: numbers))
        return FocusCardRenderer.picture(content, size: layout.size, scale: layout.pixelWidth / layout.size.width)
    }

    static func fileName(_ award: Award, layout: AwardShareLayout) -> String {
        "Eyezen \(award.title) \(layout.title).png"
    }
}

/// Preview, pick and share an award's picture.
struct AwardShareSheet: View {
    let progress: AwardProgress

    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var layout: AwardShareLayout = .story
    @State private var image: NSImage?
    @State private var copied = false

    var body: some View {
        let numbers = AwardShareNumbers.make(progress, rings: model.rings)
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Share your award").title(24)
                    Text(layout == .story ? "Sized for a story: 1080 × 1920." : "Sized for a post: 1080 × 1350, with the day's rings.")
                        .font(.system(size: 12))
                        .foregroundStyle(.soft)
                }
                Spacer()
                Picker("Layout", selection: $layout) {
                    ForEach(AwardShareLayout.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
            }

            let previewHeight: CGFloat = 480
            let scale = previewHeight / layout.size.height
            Group {
                if layout == .story {
                    AwardStoryView(award: progress.award, numbers: numbers)
                } else {
                    AwardPostView(award: progress.award, numbers: numbers)
                }
            }
            .scaleEffect(scale, anchor: .topLeading)
            .frame(width: layout.size.width * scale, height: previewHeight, alignment: .topLeading)
            .clipShape(RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
            .frame(maxWidth: .infinity)

            HStack(spacing: 10) {
                Button {
                    guard let image else { return }
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.writeObjects([image])
                    withAnimation { copied = true }
                } label: {
                    Label(copied ? "Copied" : "Copy Image", systemImage: copied ? "checkmark" : "doc.on.doc")
                }
                .keyboardShortcut("c", modifiers: .command)
                Button { save() } label: { Label("Save…", systemImage: "arrow.down.circle") }
                    .keyboardShortcut("s", modifiers: .command)
                Spacer()
                if let image {
                    ShareLink(item: Image(nsImage: image),
                              preview: SharePreview(progress.award.title, image: Image(nsImage: image))) {
                        Label("Share…", systemImage: "square.and.arrow.up")
                    }
                }
                Button("Done") { dismiss() }
                    .keyboardShortcut(.cancelAction)
            }
            .controlSize(.large)
        }
        .padding(22)
        .frame(width: 520)
        .pageText()
        .background(Theme.ground)
        .task(id: layout) {
            copied = false
            image = AwardShareRenderer.image(progress.award, numbers: numbers, layout: layout)
        }
    }

    private func save() {
        guard let image, let data = FocusCardRenderer.png(image) else { return }
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.png]
        panel.nameFieldStringValue = AwardShareRenderer.fileName(progress.award, layout: layout)
        panel.canCreateDirectories = true
        guard panel.runModal() == .OK, let url = panel.url else { return }
        try? data.write(to: url)
    }
}
