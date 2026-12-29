import SwiftUI

/// A year of day prints: a cell for every day, coloured by what you choose, the year's totals,
/// the day you pick drawn in full, your top apps week by week, and when in the week you work.
struct YearView: View {
    @Binding var day: Date

    @Environment(AppModel.self) private var model
    @State private var year = Calendar.current.component(.year, from: .now)
    @State private var years: [Int] = []
    @State private var mode: Mode = .top
    @State private var printYear: PrintYear?
    @State private var selected = Calendar.current.startOfDay(for: .now)
    @State private var selectedPrint: DayPrint?
    @State private var pickedDay = false
    @State private var sharing: DayReport?

    enum Mode: String, CaseIterable, Identifiable {
        case top, hours, breaks, rings

        var id: String { rawValue }

        var title: String {
            switch self {
            case .top: "What you did"
            case .hours: "Hours"
            case .breaks: "Breaks"
            case .rings: "Rings"
            }
        }

        var note: String {
            switch self {
            case .top: "Each day in the colour of what you did most. Brighter days are longer days."
            case .hours: "Brighter days are longer days at your Mac."
            case .breaks: "Brighter days had more breaks."
            case .rings: "The brightest days closed all three rings."
            }
        }

        /// The colour for a scale; nil when each day takes its own.
        var hue: Color? {
            switch self {
            case .top: nil
            case .hours: Theme.accent
            case .breaks: Theme.calm
            case .rings: Color(hex: 0xFB923C)
            }
        }

        func level(of dayPrint: DayPrint) -> Int {
            switch self {
            case .top, .hours:
                let hours = dayPrint.activeMinutes / 60
                return hours < 3 ? 1 : hours < 6 ? 2 : hours < 9 ? 3 : 4
            case .breaks:
                let breaks = dayPrint.breakCount
                return breaks < 3 ? 1 : breaks < 6 ? 2 : breaks < 9 ? 3 : 4
            case .rings:
                return (dayPrint.ringsClosed ?? 0) + 1
            }
        }

        func color(of dayPrint: DayPrint) -> Color {
            (hue ?? dayPrint.topCategory?.color ?? .gray).opacity(DayPrint.strength[level(of: dayPrint)])
        }
    }

    var body: some View {
        DashboardPage(title: "Your Year", subtitle: subtitle) {
            ProLocked(feature: .history) {
                VStack(alignment: .leading, spacing: 18) {
                    calendarCard
                    selectedCard
                    HStack(alignment: .top, spacing: 12) {
                        appsCard
                        rhythmCard
                    }
                    .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .task(id: "\(year)-\(model.prints.revision)-\(model.tracker.revision)") {
            reload()
            await model.collectDayPrints()
        }
        .onChange(of: selected) { selectedPrint = model.dayPrint(for: selected) }
        .sheet(item: $sharing) { ShareCardSheet(report: $0) }
    }

    private var subtitle: String {
        guard let printYear, printYear.collected > 0 else {
            return "Every day you spend at your Mac adds a print. Your collection fills in here."
        }
        return printYear.collected == 1 ? "1 day collected in \(String(year))." : "\(printYear.collected) days collected in \(String(year))."
    }

    private func reload() {
        let calendar = Calendar.current
        let now = model.stats.now()
        var prints = Array(model.prints.all.values)
        // Today, and last night until 5 am, aren't saved yet: draw them as they stand.
        for offset in 0...1 {
            guard let date = calendar.date(byAdding: .day, value: -offset, to: now) else { continue }
            let live = model.dayPrint(for: date)
            prints.removeAll { calendar.isDate($0.day, inSameDayAs: live.day) }
            prints.append(live)
        }
        let thisYear = calendar.component(.year, from: now)
        years = Set(prints.filter(\.isCollected).map { calendar.component(.year, from: $0.day) } + [thisYear]).sorted()
        printYear = PrintYear.make(year: year, prints: prints, today: now, calendar: calendar)
        if !pickedDay, let latest = prints.filter({ $0.isCollected && calendar.component(.year, from: $0.day) == year }).map(\.day).max() {
            selected = latest
        }
        selectedPrint = model.dayPrint(for: selected)
    }

    // MARK: Calendar

    private var calendarCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                Picker("Colour days by", selection: $mode) {
                    ForEach(Mode.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
                Spacer()
                if years.count > 1 {
                    ControlGroup {
                        Button { step(-1) } label: { Image(systemName: "chevron.left") }
                            .disabled(year == years.first)
                            .help("The year before")
                        Button { step(1) } label: { Image(systemName: "chevron.right") }
                            .disabled(year == years.last)
                            .help("The year after")
                    }
                    .fixedSize()
                }
                Text(String(year))
                    .font(.system(size: 15, weight: .semibold).monospacedDigit())
            }

            if let printYear {
                YearCalendar(year: printYear, mode: mode, selected: $selected) { pickedDay = true }
                legend(printYear)
                Divider()
                stats(printYear)
            }
        }
        .card(padding: 16)
    }

    private func step(_ delta: Int) {
        guard let index = years.firstIndex(of: year), years.indices.contains(index + delta) else { return }
        year = years[index + delta]
        pickedDay = false
    }

    @ViewBuilder
    private func legend(_ printYear: PrintYear) -> some View {
        HStack(spacing: 14) {
            if let hue = mode.hue {
                DayPrintLegend(hue: hue, showsBreak: false)
            } else {
                ForEach(topCategories(printYear), id: \.self) { category in
                    HStack(spacing: 5) {
                        RoundedRectangle(cornerRadius: 2.5, style: .continuous).fill(category.color).frame(width: 10, height: 10)
                        Text(category.title)
                    }
                }
            }
            Text(mode.note).foregroundStyle(.tertiary)
        }
        .font(.system(size: 11))
        .foregroundStyle(.secondary)
    }

    private func topCategories(_ printYear: PrintYear) -> [ActivityCategory] {
        var days: [ActivityCategory: Int] = [:]
        for week in printYear.weeks {
            for case let day? in week where day.isCollected {
                if let category = day.print?.topCategory { days[category, default: 0] += 1 }
            }
        }
        return days.sorted { ($0.value, $1.key.rawValue) > ($1.value, $0.key.rawValue) }.prefix(5).map(\.key)
    }

    private func stats(_ printYear: PrintYear) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 36) {
            stat("\(printYear.collected)", printYear.collected == 1 ? "Day collected" : "Days collected")
            stat("\(Int((printYear.activeMinutes / 60).rounded()))", "Hours at your Mac")
            stat(printYear.longestStreak == 1 ? "1 day" : "\(printYear.longestStreak) days", "Longest streak")
            if let app = printYear.apps.first {
                stat(app.name, "Most used, \(Int((app.total / 60).rounded())) hours")
            }
        }
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(.system(size: 20, weight: .semibold, design: .rounded).monospacedDigit())
                .lineLimit(1)
            Text(label)
                .font(.system(size: 11.5))
                .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }

    // MARK: The day you picked

    private var selectedCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(selected, format: .dateTime.weekday(.wide).day().month(.wide))
                    .font(.system(size: 15, weight: .semibold))
                if let selectedPrint, let number = model.collectionNumber(of: selectedPrint) {
                    Text("Day \(number) of your collection")
                        .font(.system(size: 11.5))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("Show in Today") {
                    day = selected
                    model.dashboardRoute = .page(.today)
                }
                Button {
                    sharing = DayReport.make(model: model, day: selected)
                } label: {
                    Label("Share", systemImage: "square.and.arrow.up")
                }
                .disabled(!(selectedPrint?.isCollected ?? false))
            }
            .controlSize(.small)

            if let selectedPrint, selectedPrint.isCollected {
                DayPrintStats(print: selectedPrint, valueSize: 18, labelSize: 11, spacing: 28)
                FittedDayPrint(print: selectedPrint)
            } else {
                EmptyHint(symbol: "square.grid.3x3", title: "Nothing collected on this day",
                          message: "Pick a coloured day in the calendar to see its print.")
                    .frame(height: 140)
            }
        }
        .card(padding: 16)
    }

    // MARK: Apps and rhythm

    private var appsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Top apps, week by week")
            if let printYear, !printYear.apps.isEmpty {
                ForEach(printYear.apps) { app in
                    VStack(alignment: .leading, spacing: 5) {
                        HStack(spacing: 7) {
                            AppIcon(bundleID: app.bundleID, size: 16)
                            Text(app.name).font(.system(size: 12, weight: .medium)).lineLimit(1)
                            Spacer()
                            Text("\(Int((app.total / 60).rounded()))h")
                                .font(.system(size: 11).monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                        HStack(spacing: 1.5) {
                            ForEach(app.weeks.indices, id: \.self) { week in
                                let hours = app.weeks[week] / 60
                                let level = hours <= 0 ? 0 : hours < 2 ? 1 : hours < 5 ? 2 : hours < 10 ? 3 : 4
                                RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                                    .fill(Color.primary.opacity(0.07))
                                    .overlay {
                                        if level > 0 {
                                            RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                                                .fill(app.category.color.opacity(DayPrint.strength[level]))
                                        }
                                    }
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 16)
                                    .help("Week \(week + 1): \(Format.duration(app.weeks[week] * 60))")
                            }
                        }
                        .accessibilityHidden(true)
                    }
                    .accessibilityElement(children: .combine)
                }
            } else {
                EmptyHint(symbol: "square.grid.2x2", title: "No apps yet")
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .card(padding: 16)
    }

    private var rhythmCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "When you work", trailing: "all year")
            if let printYear, printYear.collected > 0 {
                let peak = printYear.rhythm.flatMap { $0 }.max() ?? 1
                let symbols = Calendar.current.shortWeekdaySymbols
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 3) {
                        Color.clear.frame(width: 30, height: 1)
                        ForEach(0..<DayPrint.hourCount, id: \.self) { column in
                            let hour = DayPrint.clockHour(ofColumn: column)
                            Text(hour.isMultiple(of: 6) ? DayPrintGrid.axisLabel(hour) : "")
                                .font(.system(size: 9.5))
                                .foregroundStyle(.secondary)
                                .fixedSize()
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    ForEach(0..<7, id: \.self) { row in
                        HStack(spacing: 3) {
                            Text(symbols[printYear.weekdays[row]])
                                .font(.system(size: 10.5))
                                .foregroundStyle(.secondary)
                                .frame(width: 30, alignment: .leading)
                            ForEach(0..<DayPrint.hourCount, id: \.self) { column in
                                let minutes = printYear.rhythm[row][column]
                                let share = peak > 0 ? minutes / peak : 0
                                let level = minutes <= 0 ? 0 : share < 0.25 ? 1 : share < 0.5 ? 2 : share < 0.75 ? 3 : 4
                                RoundedRectangle(cornerRadius: 2.5, style: .continuous)
                                    .fill(Color.primary.opacity(0.07))
                                    .overlay {
                                        if level > 0 {
                                            RoundedRectangle(cornerRadius: 2.5, style: .continuous)
                                                .fill(Theme.accent.opacity(DayPrint.strength[level]))
                                        }
                                    }
                                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                                    .help("\(symbols[printYear.weekdays[row]]), \(DayPrintGrid.hourName(column)): \(Int((minutes / 60).rounded())) hours this year")
                            }
                        }
                        // The rows grow to fill the card when the one beside it is taller.
                        .frame(minHeight: 13, maxHeight: 26)
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("When in the week you work, by weekday and hour")
            } else {
                EmptyHint(symbol: "clock", title: "Nothing yet")
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .card(padding: 16)
    }
}

extension DayReport: Identifiable {
    var id: Date { day }
}

/// The year's calendar: a column per week, a row per weekday, a cell per day.
struct YearCalendar: View {
    let year: PrintYear
    let mode: YearView.Mode
    @Binding var selected: Date
    var onPick: () -> Void = {}

    @State private var width: CGFloat = 0

    private static let labelWidth: CGFloat = 30
    private var labelWidth: CGFloat { Self.labelWidth }
    private var cell: CGFloat { Self.metrics(width: width, columns: year.weeks.count).cell }
    private var gap: CGFloat { Self.metrics(width: width, columns: year.weeks.count).gap }

    /// The largest cells that fit the whole year in `width`, set closer together when it's tight.
    static func metrics(width: CGFloat, columns: Int) -> (cell: CGFloat, gap: CGFloat) {
        func cell(gap: CGFloat) -> CGFloat {
            ((width - labelWidth - gap * CGFloat(columns)) / CGFloat(max(1, columns))).rounded(.down)
        }
        let gap: CGFloat = cell(gap: 3) < 9 ? 2 : 3
        return (max(5, min(18, cell(gap: gap))), gap)
    }

    var body: some View {
        let calendar = Calendar.current
        let symbols = calendar.shortWeekdaySymbols
        let monthSymbols = calendar.shortMonthSymbols
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: gap) {
                Color.clear.frame(width: labelWidth, height: 1)
                ForEach(year.weeks.indices, id: \.self) { column in
                    Text(year.months[column].map { monthSymbols[$0 - 1] } ?? "")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                        .fixedSize()
                        .frame(width: cell, alignment: .leading)
                }
            }
            .accessibilityHidden(true)
            HStack(alignment: .top, spacing: gap) {
                VStack(alignment: .leading, spacing: gap) {
                    ForEach(0..<7, id: \.self) { row in
                        Text(row.isMultiple(of: 2) ? symbols[year.weekdays[row]] : "")
                            .font(.system(size: 10))
                            .foregroundStyle(.secondary)
                            .frame(width: labelWidth, height: cell, alignment: .leading)
                    }
                }
                .accessibilityHidden(true)
                ForEach(year.weeks.indices, id: \.self) { column in
                    VStack(spacing: gap) {
                        ForEach(0..<7, id: \.self) { row in
                            dayCell(year.weeks[column][row])
                        }
                    }
                }
            }
        }
        // A minimum of 0, so the drawn cells don't hold the page at the width they were made for.
        .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
    }

    @ViewBuilder
    private func dayCell(_ day: PrintYear.Day?) -> some View {
        let shape = RoundedRectangle(cornerRadius: max(2, cell * 0.22), style: .continuous)
        if let day {
            if let dayPrint = day.print, day.isCollected {
                let isSelected = Calendar.current.isDate(day.date, inSameDayAs: selected)
                Button {
                    selected = day.date
                    onPick()
                } label: {
                    shape.fill(Color.primary.opacity(0.07))
                        .overlay { shape.fill(mode.color(of: dayPrint)) }
                        .overlay { if isSelected { shape.strokeBorder(Color.primary, lineWidth: 1.5) } }
                        .frame(width: cell, height: cell)
                        .contentShape(shape)
                }
                .buttonStyle(.plain)
                .help(Self.describe(day.date, dayPrint))
                .accessibilityLabel(Self.describe(day.date, dayPrint))
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            } else if day.isFuture {
                shape.strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
                    .frame(width: cell, height: cell)
                    .accessibilityHidden(true)
            } else {
                shape.fill(Color.primary.opacity(0.07))
                    .frame(width: cell, height: cell)
                    .help("\(day.date.formatted(.dateTime.weekday(.wide).day().month(.wide))): nothing collected")
                    .accessibilityHidden(true)
            }
        } else {
            Color.clear.frame(width: cell, height: cell)
        }
    }

    private static func describe(_ date: Date, _ dayPrint: DayPrint) -> String {
        var parts = ["\(date.formatted(.dateTime.weekday(.wide).day().month(.wide))): \(Format.duration(dayPrint.activeMinutes * 60)) active"]
        if let category = dayPrint.topCategory { parts.append("mostly \(category.title.lowercased())") }
        parts.append(dayPrint.breakCount == 1 ? "1 break" : "\(dayPrint.breakCount) breaks")
        if let rings = dayPrint.ringsClosed { parts.append("\(rings) of 3 rings") }
        return parts.joined(separator: ", ")
    }
}
