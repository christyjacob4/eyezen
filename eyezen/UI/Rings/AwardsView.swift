import SwiftUI

/// The Awards page: every award, earned or on its way, and one in detail with a way to share it.
struct AwardsView: View {
    enum Filter: String, CaseIterable, Identifiable {
        case all, earned, progress
        var id: String { rawValue }
        var title: String {
            switch self {
            case .all: "All"
            case .earned: "Earned"
            case .progress: "In progress"
            }
        }
    }

    @Environment(AppModel.self) private var model
    @State private var filter: Filter = .all
    @State private var selectedID: String?
    @State private var sharing: AwardProgress?

    var body: some View {
        let gallery = model.rings.gallery
        let earnedCount = gallery.filter(\.earned).count
        DashboardPage(title: "Awards", subtitle: "\(earnedCount) earned. Rings and streaks unlock new ones as you go.") {
            ProLocked(feature: .ringsAndAwards) {
                VStack(alignment: .leading, spacing: 16) {
                    Picker("Show", selection: $filter) {
                        ForEach(Filter.allCases) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .fixedSize()

                    let shown = gallery.filter { progress in
                        switch filter {
                        case .all: true
                        case .earned: progress.earned
                        case .progress: !progress.earned
                        }
                    }
                    let selected = gallery.first { $0.award.id == selectedID } ?? shown.first ?? gallery.first
                    HStack(alignment: .top, spacing: 16) {
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3), spacing: 12) {
                            ForEach(shown, id: \.award.id) { progress in
                                AwardCard(progress: progress, selected: progress.award.id == selected?.award.id) {
                                    selectedID = progress.award.id
                                }
                            }
                        }
                        if let selected {
                            AwardDetail(progress: selected) { sharing = selected }
                                .frame(width: 300)
                        }
                    }
                }
            }
        }
        .sheet(item: Binding(get: { sharing.map(SharedAward.init) }, set: { if $0 == nil { sharing = nil } })) { item in
            AwardShareSheet(progress: item.progress)
        }
    }
}

/// Wraps an award for `sheet(item:)`.
struct SharedAward: Identifiable {
    let progress: AwardProgress
    var id: String { progress.award.id }
}

private struct AwardCard: View {
    let progress: AwardProgress
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                MedalView(award: progress.award, earned: progress.earned)
                    .frame(width: 80, height: 80)
                    .opacity(progress.earned ? 1 : 0.85)
                Text(progress.award.title)
                    .font(.system(size: 13, weight: .semibold))
                    .lineLimit(1)
                Text(AwardText.short(progress))
                    .font(.system(size: 11.5))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .minimumScaleFactor(0.85)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .padding(.horizontal, 10)
            .background(Theme.cardFill, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(selected ? Theme.accent : Theme.cardStroke, lineWidth: selected ? 2 : 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(progress.award.title), \(AwardText.status(progress))")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

private struct AwardDetail: View {
    let progress: AwardProgress
    let share: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            MedalView(award: progress.award, earned: progress.earned)
                .frame(width: 150, height: 150)
                .opacity(progress.earned ? 1 : 0.85)
            Text(progress.award.title)
                .font(.system(size: 21, weight: .semibold))
                .multilineTextAlignment(.center)
            Text(progress.award.description)
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            if progress.earned {
                Text(AwardText.status(progress))
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(Theme.accent)
                Button(action: share) { Label("Share", systemImage: "square.and.arrow.up") }
                    .buttonStyle(BrandButtonStyle())
                    .padding(.top, 4)
            } else {
                VStack(spacing: 6) {
                    ProgressView(value: progress.fraction)
                        .tint(MedalView.colors(progress.award.palette).stroke)
                    Text(progress.detail)
                        .font(.system(size: 12.5))
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 4)
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .card(padding: 0)
    }
}

/// Words about an award's state.
enum AwardText {
    /// "Earned on 3 November", "Last earned yesterday", "5 of 7 days".
    static func status(_ progress: AwardProgress) -> String {
        guard progress.earned else { return progress.detail }
        if progress.award.repeats, let last = progress.lastEarnedOn {
            return "Last earned \(relative(last))"
        }
        guard let date = progress.earnedOn else { return "Earned" }
        return "Earned \(relative(date, prefix: "on "))"
    }

    /// The same, short enough for a card: "Earned 3 May", "Earned 12 times", "14 of 20 days".
    static func short(_ progress: AwardProgress) -> String {
        guard progress.earned else {
            return progress.detail.split(separator: ",").first.map(String.init) ?? progress.detail
        }
        if progress.award.repeats, progress.count > 1 { return "Earned \(progress.count) times" }
        guard let date = progress.earnedOn else { return "Earned" }
        let calendar = Calendar.current
        if calendar.isDateInToday(date) { return "Earned today" }
        if calendar.isDateInYesterday(date) { return "Earned yesterday" }
        return "Earned \(date.formatted(.dateTime.day().month(.abbreviated)))"
    }

    private static func relative(_ date: Date, prefix: String = "") -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) { return "today" }
        if calendar.isDateInYesterday(date) { return "yesterday" }
        return prefix + date.formatted(.dateTime.day().month(.wide))
    }
}

// MARK: - New award

/// The moment an award is earned, shown over the dashboard: the medal, what it's for, and a
/// way to share it.
struct NewAwardSheet: View {
    let award: Award

    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var sharing = false

    var body: some View {
        let progress = model.rings.gallery.first { $0.award.id == award.id }
            ?? AwardProgress(award: award, earned: true, fraction: 1, detail: "", remaining: "", earnedOn: .now)
        if sharing {
            AwardShareSheet(progress: progress)
        } else {
            HStack(alignment: .center, spacing: 22) {
                MedalView(award: award)
                    .frame(width: 104, height: 104)
                VStack(alignment: .leading, spacing: 6) {
                    Text("New award")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(MedalView.colors(award.palette).stroke)
                    Text(award.title)
                        .font(.system(size: 20, weight: .semibold))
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
                        .controlSize(.large)
                    }
                    .padding(.top, 8)
                }
            }
            .padding(28)
            .frame(width: 440)
        }
    }
}
