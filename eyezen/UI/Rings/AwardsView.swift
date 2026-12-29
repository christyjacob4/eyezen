import SwiftUI

/// The Awards page: the whole collection in its five families, each medal with what earns
/// it and where it stands. A medal opens its detail, with a way to share it.
struct AwardsView: View {
    @Environment(AppModel.self) private var model
    @State private var detail: AwardProgress?

    var body: some View {
        let gallery = model.rings.gallery
        let collected = gallery.filter(\.earned).count
        let total = gallery.reduce(0) { $0 + $1.count }
        DashboardPage(title: "Awards",
                      subtitle: "\(collected) of \(gallery.count) in your collection, \(total) earned in all.") {
            ProLocked(feature: .ringsAndAwards) {
                VStack(alignment: .leading, spacing: 30) {
                    ForEach(Award.Family.allCases, id: \.self) { family in
                        let items = gallery.filter { $0.award.family == family }
                        if !items.isEmpty {
                            AwardSection(family: family, items: items) { detail = $0 }
                        }
                    }
                }
            }
        }
        .sheet(item: Binding(get: { detail.map(SharedAward.init) }, set: { if $0 == nil { detail = nil } })) { item in
            AwardDetailSheet(progress: item.progress)
        }
    }
}

/// Wraps an award for `sheet(item:)`.
struct SharedAward: Identifiable {
    let progress: AwardProgress
    var id: String { progress.award.id }
}

private struct AwardSection: View {
    let family: Award.Family
    let items: [AwardProgress]
    let open: (AwardProgress) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Text(family.title).font(.system(size: 17, weight: .semibold))
                Text(family.blurb).font(.system(size: 13)).foregroundStyle(.secondary)
            }
            Divider()
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 136, maximum: 190), spacing: 10, alignment: .top)], spacing: 14) {
                ForEach(items, id: \.award.id) { progress in
                    AwardTile(progress: progress) { open(progress) }
                }
            }
        }
    }
}

private struct AwardTile: View {
    let progress: AwardProgress
    let action: () -> Void
    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            VStack(spacing: 5) {
                PremiumMedal(award: progress.award, earned: progress.earned, count: progress.count)
                    .frame(width: 120, height: 133)
                    .scaleEffect(hovering ? 1.04 : 1)
                Text(progress.award.title)
                    .font(.system(size: 13.5, weight: .semibold))
                    .lineLimit(1)
                // Two lines whether or not the rule needs them, so the line below sits at the
                // same height across a row. Nothing shrinks to fit: every tile is set in one size.
                Text(progress.award.rule)
                    .font(.system(size: 11.5))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2, reservesSpace: true)
                Text(AwardText.short(progress))
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(progress.earned ? Theme.accent : Color.secondary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                if !progress.earned, progress.fraction > 0 {
                    ProgressView(value: min(1, progress.fraction))
                        .progressViewStyle(.linear)
                        .tint(Color.secondary)
                        .frame(width: 84)
                        .scaleEffect(y: 0.7)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { over in withAnimation(.spring(duration: 0.3, bounce: 0.3)) { hovering = over } }
        .accessibilityLabel("\(progress.award.title), \(AwardText.status(progress))")
        .accessibilityHint("Shows the award")
    }
}

// MARK: - Detail

/// One award up close, on a dark stage: the medal tilts and catches the light under the
/// pointer, with how many times it's been earned, progress to the next, each time it was
/// earned, and a way to share it.
struct AwardDetailSheet: View {
    let progress: AwardProgress

    @Environment(\.dismiss) private var dismiss
    @State private var tilt = CGPoint.zero
    @State private var sharing = false

    var body: some View {
        if sharing {
            AwardShareSheet(progress: progress)
        } else {
            stage
        }
    }

    private var stage: some View {
        let award = progress.award
        let accent = MedalStyle.accent(award, dark: true)
        return HStack(alignment: .center, spacing: 44) {
            medal
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(award.family.singular)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(accent)
                    Text(award.title)
                        .font(.system(size: 34, weight: .semibold))
                        .tracking(-0.6)
                    Text(award.sentence(earned: progress.earned))
                        .font(.system(size: 14.5))
                        .foregroundStyle(.white.opacity(0.7))
                        .fixedSize(horizontal: false, vertical: true)
                }

                if progress.earned {
                    if award.repeats {
                        HStack(alignment: .firstTextBaseline, spacing: 10) {
                            Text("×\(progress.count)")
                                .font(.system(size: 50, weight: .semibold, design: .rounded))
                                .monospacedDigit()
                            Text(progress.summary.isEmpty ? (progress.count == 1 ? "earned once" : "earned") : "earned, \(progress.summary)")
                                .font(.system(size: 14))
                                .foregroundStyle(.white.opacity(0.7))
                        }
                    } else {
                        Text(AwardText.status(progress))
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(accent)
                    }
                }

                if award.repeats || !progress.earned {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text(progress.earned ? "Toward the \(AwardText.ordinal(progress.count + 1))" : "Toward the first")
                                .font(.system(size: 13, weight: .medium))
                            Spacer()
                            Text(progress.detail.replacingOccurrences(of: " towards the next", with: ""))
                                .font(.system(size: 13))
                                .foregroundStyle(.white.opacity(0.65))
                                .lineLimit(1)
                        }
                        MetalBar(fraction: progress.fraction, metal: award.metal)
                    }
                }

                if award.repeats, !progress.instances.isEmpty {
                    history
                }

                HStack(spacing: 10) {
                    if progress.earned {
                        Button { sharing = true } label: { Label("Share", systemImage: "square.and.arrow.up") }
                            .buttonStyle(BrandButtonStyle())
                    }
                    // Same height and corners as Share, so the pair reads as one row.
                    Button("Done") { dismiss() }
                        .buttonStyle(QuietButtonStyle())
                        .keyboardShortcut(.cancelAction)
                }
                .padding(.top, 4)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 48)
        .padding(.vertical, 40)
        .frame(width: 820, height: 500)
        .background(
            RadialGradient(colors: [Color(hex: 0x2A2F3B), Color(hex: 0x171A21), Color(hex: 0x0F1116)],
                           center: UnitPoint(x: 0.27, y: 0.5), startRadius: 0, endRadius: 560)
        )
        .environment(\.colorScheme, .dark)
    }

    /// The medal, tilting toward the pointer with a highlight that follows it. It's always in
    /// colour here, even before it's earned: the Awards page keeps the silhouette, and this
    /// is the preview of what you're working toward.
    private var medal: some View {
        ZStack {
            PremiumMedal(award: progress.award, earned: true, count: progress.earned ? progress.count : 0, shine: true)
                .frame(width: 290, height: 322)
            Circle()
                .fill(RadialGradient(colors: [.white.opacity(0.32), .white.opacity(0)],
                                     center: UnitPoint(x: 0.5 + tilt.x * 0.7, y: 0.42 + tilt.y * 0.7),
                                     startRadius: 0, endRadius: 120))
                .frame(width: 262, height: 262)
                .offset(y: -14)
                .blendMode(.screen)
                .allowsHitTesting(false)
            if !progress.earned {
                Text("Not earned yet")
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.85))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(.black.opacity(0.55), in: Capsule())
                    .overlay(Capsule().strokeBorder(.white.opacity(0.18)))
                    .offset(y: 150)
            }
        }
        .rotation3DEffect(.degrees(Double(-tilt.y) * 18), axis: (x: 1, y: 0, z: 0), perspective: 0.45)
        .rotation3DEffect(.degrees(Double(tilt.x) * 22), axis: (x: 0, y: 1, z: 0), perspective: 0.45)
        .frame(width: 320, height: 380)
        .contentShape(Rectangle())
        .onContinuousHover { phase in
            switch phase {
            case .active(let location):
                withAnimation(.easeOut(duration: 0.12)) {
                    tilt = CGPoint(x: location.x / 320 - 0.5, y: location.y / 380 - 0.5)
                }
            case .ended:
                withAnimation(.spring(duration: 0.6, bounce: 0.35)) { tilt = .zero }
            }
        }
    }

    /// The last few times it was earned, numbered.
    private var history: some View {
        let shown = Array(progress.instances.suffix(7))
        let firstNumber = progress.count - shown.count + 1
        return VStack(alignment: .leading, spacing: 10) {
            Text("Each time you earned it")
                .font(.system(size: 13, weight: .semibold))
            HStack(spacing: 8) {
                ForEach(Array(shown.enumerated()), id: \.offset) { index, date in
                    VStack(spacing: 3) {
                        Text(AwardText.ordinal(firstNumber + index))
                            .font(.system(size: 14, weight: .semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                        Text(date.formatted(.dateTime.day().month(.abbreviated)))
                            .font(.system(size: 10.5))
                            .foregroundStyle(.white.opacity(0.65))
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
                    .background(.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).strokeBorder(.white.opacity(0.08)))
                }
            }
        }
    }
}

/// A progress bar in the award's metal.
struct MetalBar: View {
    let fraction: Double
    let metal: Award.Metal

    var body: some View {
        let colors = MedalStyle.metal(metal)
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule().fill(.white.opacity(0.1))
                Capsule()
                    .fill(LinearGradient(colors: [colors[1], colors[2], colors[3]], startPoint: .leading, endPoint: .trailing))
                    .frame(width: max(8, geometry.size.width * min(1, max(0, fraction))))
            }
        }
        .frame(height: 8)
        .accessibilityElement()
        .accessibilityValue("\(Int((min(1, fraction) * 100).rounded())) percent")
    }
}

/// Words about an award's state.
enum AwardText {
    /// "Earned on 3 November", "Earned 7 times, last on 26 November", "5 of 7 days".
    static func status(_ progress: AwardProgress) -> String {
        guard progress.earned else { return progress.detail }
        if progress.award.repeats, progress.count > 1, let last = progress.lastEarnedOn {
            return "Earned \(progress.count) times, last \(relative(last, prefix: "on "))"
        }
        guard let date = progress.earnedOn else { return "Earned" }
        return "Earned \(relative(date, prefix: "on "))"
    }

    /// The same, short enough for a tile: "140 hours so far", "Earned 38 times", "Earned 3 May", "14 of 20 days".
    static func short(_ progress: AwardProgress) -> String {
        guard progress.earned else {
            // The first clause only: "A day was missed this month", without the sentence after it.
            let clause = progress.detail.split(separator: ",").first.map(String.init) ?? progress.detail
            return clause.components(separatedBy: ". ").first ?? clause
        }
        if progress.award.family == .milestone, !progress.summary.isEmpty { return progress.summary }
        if progress.award.repeats, progress.count > 1 { return "Earned \(progress.count) times" }
        guard let date = progress.earnedOn else { return "Earned" }
        let calendar = Calendar.current
        if calendar.isDateInToday(date) { return "Earned today" }
        if calendar.isDateInYesterday(date) { return "Earned yesterday" }
        return "Earned \(date.formatted(.dateTime.day().month(.abbreviated)))"
    }

    /// "1st", "2nd", "8th".
    static func ordinal(_ number: Int) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .ordinal
        return formatter.string(from: NSNumber(value: number)) ?? "\(number)"
    }

    private static func relative(_ date: Date, prefix: String = "") -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) { return "today" }
        if calendar.isDateInYesterday(date) { return "yesterday" }
        return prefix + date.formatted(.dateTime.day().month(.wide))
    }
}

// MARK: - New award

/// The moment an award is earned, shown over the dashboard: the medal catching the light,
/// what it's for, how many times now, and a way to share it.
struct NewAwardSheet: View {
    let award: Award

    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var sharing = false

    var body: some View {
        let progress = model.rings.progress(for: award.id)
            ?? AwardProgress(award: award, instances: [.now], fraction: 1, detail: "", remaining: "")
        if sharing {
            AwardShareSheet(progress: progress)
        } else {
            HStack(alignment: .center, spacing: 24) {
                PremiumMedal(award: award, count: progress.count, shine: true)
                    .frame(width: 128, height: 142)
                VStack(alignment: .leading, spacing: 6) {
                    Text(progress.count > 1 ? "Earned again" : "New award")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(MedalStyle.accent(award, dark: false))
                    Text(progress.count > 1 ? "\(award.title) ×\(progress.count)" : award.title)
                        .font(.system(size: 21, weight: .semibold))
                    Text(award.description)
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    HStack(spacing: 8) {
                        Button("Share") { sharing = true }
                            .buttonStyle(BrandButtonStyle())
                        Button("See all awards") {
                            model.openDashboard(.awards)
                            dismiss()
                        }
                        .buttonStyle(QuietButtonStyle())
                    }
                    .padding(.top, 8)
                }
            }
            .padding(28)
            .frame(width: 480)
        }
    }
}
