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

/// The story: the award's medal over faint rings, what it's for, the week's numbers and the
/// Eyezen mark.
struct AwardStoryView: View {
    let award: Award
    let numbers: AwardShareNumbers
    var background = Color(hex: 0x132A4A)

    var body: some View {
        ZStack(alignment: .top) {
            background
            ZStack {
                ForEach([196.0, 160, 124], id: \.self) { radius in
                    Circle()
                        .stroke(.white.opacity(radius == 196 ? 0.05 : (radius == 160 ? 0.06 : 0.07)), lineWidth: 22)
                        .frame(width: radius * 2, height: radius * 2)
                }
            }
            .frame(width: 405, height: 405)
            .offset(y: 110)

            VStack(spacing: 0) {
                Text(numbers.count > 1 ? "Earned \(numbers.count) times" : "New award")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(MedalStyle.accent(award, dark: true))
                PremiumMedal(award: award, count: numbers.count)
                    .frame(width: 224, height: 249)
                    .padding(.top, 38)
                Text(numbers.count > 1 ? "\(award.title) ×\(numbers.count)" : award.title)
                    .font(.system(size: 38, weight: .semibold))
                    .tracking(-0.7)
                    .padding(.top, 48)
                Text(award.description)
                    .font(.system(size: 15))
                    .foregroundStyle(.white.opacity(0.78))
                    .multilineTextAlignment(.center)
                    .lineSpacing(3)
                    .frame(maxWidth: 290)
                    .padding(.top, 10)
                Spacer(minLength: 0)
                HStack(spacing: 8) {
                    stat("\(numbers.breaks)", "breaks")
                    stat(Self.hours(numbers.focus), "focused")
                    stat(numbers.eyeScore.map(String.init) ?? "–", "eye score")
                }
                .padding(.vertical, 16)
                .overlay(alignment: .top) { Rectangle().fill(.white.opacity(0.14)).frame(height: 1) }
                .overlay(alignment: .bottom) { Rectangle().fill(.white.opacity(0.14)).frame(height: 1) }
                HStack(spacing: 8) {
                    EyezenMark(ring: Color(hex: 0x4ADE80), pupil: .white)
                        .frame(width: 22, height: 22)
                    Text("Eyezen").font(.system(size: 15, weight: .semibold))
                    Spacer()
                    Text("eyezen.dev").font(.system(size: 12.5)).foregroundStyle(.white.opacity(0.7))
                }
                .padding(.top, 18)
            }
            .padding(.top, 54)
            .padding(.horizontal, 34)
            .padding(.bottom, 34)
        }
        .foregroundStyle(.white)
        .frame(width: 405, height: 720)
        .environment(\.colorScheme, .dark)
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(.system(size: 22, weight: .semibold)).monospacedDigit()
            Text(label).font(.system(size: 11)).foregroundStyle(.white.opacity(0.7))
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
                Text(award.title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(RingPalette.focusText(.light))
                Spacer()
                Text(day.date.formatted(.dateTime.weekday(.wide).day().month(.wide)))
                    .font(.system(size: 12))
                    .foregroundStyle(Color(hex: 0x57534E))
            }
            Spacer(minLength: 0)
            RingsView(rings: day.rings(goals), lineWidth: 22, trackOpacity: 0.16)
                .frame(width: 250, height: 250)
            Spacer(minLength: 0)
            HStack(alignment: .top, spacing: 8) {
                stat("Focus", RingPalette.focusText(.light), Format.duration(day.focus))
                stat("Rest", RingPalette.restText(.light), day.rested == 1 ? "1 break" : "\(day.rested) breaks")
                stat("Eyes", RingPalette.eyesText(.light), day.eyeExercises == 1 ? "1 exercise" : "\(day.eyeExercises) exercises")
            }
            HStack(spacing: 8) {
                EyezenMark(ring: Color(hex: 0x16A34A), pupil: Color(hex: 0x1C1917))
                    .frame(width: 20, height: 20)
                Text("Eyezen").font(.system(size: 14, weight: .semibold))
                Spacer()
                Text("eyezen.dev").font(.system(size: 12)).foregroundStyle(Color(hex: 0x57534E))
            }
            .padding(.top, 14)
            .overlay(alignment: .top) { Rectangle().fill(Color(hex: 0xE7E5E4)).frame(height: 1) }
            .padding(.top, 20)
        }
        .padding(34)
        .foregroundStyle(Color(hex: 0x1C1917))
        .frame(width: 432, height: 540)
        .background(Color(hex: 0xFAF9F6))
        .environment(\.colorScheme, .light)
    }

    private func stat(_ label: String, _ color: Color, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).font(.system(size: 12, weight: .semibold)).foregroundStyle(color)
            Text(value).font(.system(size: 20, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// The Eyezen mark on the share images: a ring around a pupil.
struct EyezenMark: View {
    let ring: Color
    let pupil: Color

    var body: some View {
        GeometryReader { geometry in
            let size = min(geometry.size.width, geometry.size.height)
            ZStack {
                Circle().stroke(ring, lineWidth: size * 0.136).padding(size * 0.11)
                Circle().fill(pupil).frame(width: size * 0.27, height: size * 0.27)
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
        }
    }
}

enum AwardShareRenderer {
    @MainActor
    static func image(_ award: Award, numbers: AwardShareNumbers, layout: AwardShareLayout) -> NSImage? {
        let content: AnyView = layout == .story
            ? AnyView(AwardStoryView(award: award, numbers: numbers))
            : AnyView(AwardPostView(award: award, numbers: numbers))
        let renderer = ImageRenderer(content: content)
        renderer.proposedSize = ProposedViewSize(layout.size)
        renderer.scale = layout.pixelWidth / layout.size.width
        return renderer.nsImage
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
                    Text("Share your award").font(.system(size: 17, weight: .semibold))
                    Text(layout == .story ? "Sized for a story: 1080 × 1920." : "Sized for a post: 1080 × 1350, with the day's rings.")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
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
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Theme.cardStroke))
            .shadow(color: .black.opacity(0.2), radius: 16, y: 8)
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
