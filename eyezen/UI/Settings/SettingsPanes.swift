import SwiftUI
import UniformTypeIdentifiers

// MARK: - Breaks

struct BreaksPane: View {
    @Environment(AppModel.self) private var model
    @State private var sounds: [String] = []

    var body: some View {
        @Bindable var prefs = model.prefs
        Form {
            Section {
                Toggle(isOn: $prefs.guidedExercises) {
                    Text("Guided eye exercises")
                    Text("Animated routines that fit the length of each break.")
                        .foregroundStyle(.soft)
                }
                if prefs.guidedExercises {
                    ForEach(ExerciseLibrary.all) { exercise in
                        Toggle(isOn: Binding(
                            get: { !prefs.disabledExercises.contains(exercise.id) },
                            set: { included in
                                if included { prefs.disabledExercises.remove(exercise.id) } else { prefs.disabledExercises.insert(exercise.id) }
                            }
                        )) {
                            Label(exercise.title, systemImage: exercise.symbol)
                        }
                        .padding(.leading, 12)
                    }
                }
                Button("Preview a break") { model.practice(ExerciseLibrary.eyeMovements) }
            } header: {
                Text("Exercises")
            } footer: {
                Text("Body exercises (stretch, water, walk) only appear in long breaks.")
                    .foregroundStyle(.soft)
            }

            Section {
                ThemePicker()
                if prefs.proUnlocked {
                    Toggle(isOn: $prefs.shuffleThemes) {
                        Text("Shuffle")
                        Text("In no particular order, and never the same one twice in a row.").foregroundStyle(.soft)
                    }
                }
                Toggle(isOn: $prefs.sceneSounds) {
                    Text("Play each scene's sound")
                    Text("Eyezen stays quiet when something else is already playing.").foregroundStyle(.soft)
                }
                if prefs.sceneSounds {
                    Toggle(isOn: $prefs.backgroundTone) {
                        Text("Add a soft background tone")
                        Text("A slow, warm hum under the water, wind or rain.").foregroundStyle(.soft)
                    }
                }
            } header: {
                HStack {
                    ProSectionHeader(title: "Scenes")
                    Spacer()
                    if prefs.proUnlocked, Set(prefs.breakThemes).isStrictSubset(of: BreakTheme.scenes) || !Set(BreakTheme.scenes).isSubset(of: prefs.breakThemes) {
                        Button("Choose every scene") { prefs.breakThemes = BreakTheme.allCases.filter { BreakTheme.scenes.contains($0) || prefs.breakThemes.contains($0) } }
                            .buttonStyle(.link)
                            .font(.system(size: 12))
                    }
                }
            } footer: {
                Text(prefs.proUnlocked ? "Each break shows the next of the ones you choose." : "Still water comes with Eyezen. The others, a new one each break, come with Pro.")
                    .foregroundStyle(.soft)
            }

            Section("Break screen") {
                Toggle("Show on all displays", isOn: $prefs.breakOnAllDisplays)
                // Without Pro, it reads off and a click opens Eyezen Pro.
                Toggle(isOn: Binding(get: { prefs.strictModeActive }, set: { on in
                    if prefs.proUnlocked { prefs.strictMode = on } else { model.openSettings(.pro) }
                })) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Strict mode")
                            Text("Esc won't end a break early. Snoozes still apply.")
                                .font(.system(size: 11))
                                .foregroundStyle(.soft)
                        }
                        Spacer()
                        ProBadge()
                    }
                }
                HStack {
                    TextField("Message", text: $prefs.customBreakMessage, prompt: Text("Shown instead of the first instruction"))
                        .disabled(!prefs.proUnlocked)
                    ProBadge()
                }
            }

            Section {
                Picker("Break starts", selection: $prefs.breakStartSound) {
                    Text("None").tag("")
                    ForEach(sounds, id: \.self) { Text($0).tag($0) }
                }
                .onChange(of: prefs.breakStartSound) { _, sound in SoundPlayer.play(sound, volume: prefs.soundVolume) }
                .disabled(!prefs.proUnlocked)
                Picker("Break ends", selection: $prefs.breakEndSound) {
                    Text("None").tag("")
                    ForEach(sounds, id: \.self) { Text($0).tag($0) }
                }
                .onChange(of: prefs.breakEndSound) { _, sound in SoundPlayer.play(sound, volume: prefs.soundVolume) }
                .disabled(!prefs.proUnlocked)
                HStack {
                    Image(systemName: "speaker.fill").foregroundStyle(.soft)
                    Slider(value: $prefs.soundVolume, in: 0...1) { editing in
                        if !editing { SoundPlayer.play(prefs.breakEndSound.isEmpty ? "Tink" : prefs.breakEndSound, volume: prefs.soundVolume) }
                    }
                    Image(systemName: "speaker.wave.3.fill").foregroundStyle(.soft)
                }
            } header: {
                ProSectionHeader(title: "Sound")
            } footer: {
                if !prefs.proUnlocked { Text("Without Pro, breaks use the standard sounds. The volume is yours either way.").foregroundStyle(.soft) }
            }

            Section {
                Toggle(isOn: $prefs.pauseMediaDuringBreaks) {
                    Text("Pause music and video during breaks")
                    Text("Sends the Play/Pause key when audio is playing, and again afterwards. Needs \(Permissions.accessibilityName).")
                        .foregroundStyle(.soft)
                }
            }
        }
        .formStyle(.grouped)
        .onAppear { sounds = SoundPlayer.systemSounds }
    }
}

/// Every theme, side by side. Pick as many as you like: they take turns.
private struct ThemePicker: View {
    @Environment(AppModel.self) private var model
    @State private var hovered: BreakTheme?

    private var prefs: Preferences { model.prefs }

    var body: some View {
        let chosen = prefs.activeThemes
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 132), spacing: 12)], alignment: .leading, spacing: 14) {
            ForEach(BreakTheme.allCases) { theme in
                let on = chosen.contains(theme)
                VStack(alignment: .leading, spacing: 6) {
                    Button { toggle(theme) } label: {
                        ThemeSwatch(theme: theme, imagePath: prefs.breakImagePath)
                            .aspectRatio(16 / 10, contentMode: .fit)
                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                            .overlay {
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .strokeBorder(on ? Theme.accent : Theme.cardStroke, lineWidth: on ? 2 : 1)
                            }
                            .overlay(alignment: .topTrailing) { mark(on: on, locked: !prefs.proUnlocked && theme != .free).padding(6) }
                            .opacity(on ? 1 : 0.6)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .overlay(alignment: .bottomTrailing) {
                        if hovered == theme, theme != .photo || !prefs.breakImagePath.isEmpty {
                            Button("Preview") { model.preview(theme) }
                                .buttonStyle(FlatButtonStyle(kind: .solid, height: 24))
                                .padding(6)
                        }
                    }
                    Text(theme.title).font(.system(size: 12))
                }
                .onHover { inside in
                    if inside { hovered = theme } else if hovered == theme { hovered = nil }
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel(theme.title)
                .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
                .accessibilityAction { toggle(theme) }
                .accessibilityAction(named: "Preview") { model.preview(theme) }
            }
        }
        .animation(.easeOut(duration: 0.15), value: chosen)
        .padding(.vertical, 4)
    }

    private func mark(on: Bool, locked: Bool) -> some View {
        Image(systemName: locked ? "lock.fill" : "checkmark")
            .font(.system(size: 9, weight: .bold))
            .foregroundStyle(on || locked ? .white : .clear)
            .frame(width: 18, height: 18)
            .background(on ? Theme.accent : Color.black.opacity(0.25), in: Circle())
    }

    private func toggle(_ theme: BreakTheme) {
        guard prefs.proUnlocked else { return theme == .free ? () : model.openSettings(.pro) }
        var chosen = Set(prefs.breakThemes)
        if chosen.contains(theme) {
            // Something has to show.
            guard chosen.count > 1 else { return NSSound.beep() }
            chosen.remove(theme)
        } else {
            if theme == .photo, !choosePhoto() { return }
            chosen.insert(theme)
        }
        prefs.breakThemes = BreakTheme.allCases.filter(chosen.contains)
    }

    private func choosePhoto() -> Bool {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image]
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return false }
        prefs.breakImagePath = url.path
        return true
    }
}

/// A theme in miniature.
private struct ThemeSwatch: View {
    let theme: BreakTheme
    let imagePath: String

    var body: some View {
        if let scene = BreakScene.scene(theme) {
            // Lights out is itself once it's dark.
            DotStill(picture: BreakPicture(scene: scene, length: 20, showsGuides: false), at: theme == .night ? 14 : 9, pitch: 1.6)
        } else if theme == .photo, let image = NSImage(contentsOfFile: imagePath) {
            Color.clear.overlay { Image(nsImage: image).resizable().aspectRatio(contentMode: .fill) }.clipped()
        } else {
            Color.primary.opacity(0.08).overlay {
                Image(systemName: theme == .photo ? "photo" : "macwindow").font(.system(size: 18)).foregroundStyle(.soft)
            }
        }
    }
}

// MARK: - Smart Pause

struct SmartPausePane: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var prefs = model.prefs
        Form {
            Section {
                let active = model.smartPause.active.sorted { $0.priority < $1.priority }
                if active.isEmpty {
                    Label("Nothing is holding your timer right now.", systemImage: "checkmark.shield")
                        .foregroundStyle(.soft)
                } else {
                    ForEach(active, id: \.self) { reason in
                        Label(reason.label, systemImage: reason.symbol).foregroundStyle(Theme.warning)
                    }
                }
            } header: {
                Text("Status")
            }

            Section {
                Toggle(isOn: $prefs.pauseForCalls) {
                    Text("Calls and meetings")
                    Text("When your camera or microphone is in use. No camera or mic permission needed.")
                        .foregroundStyle(.soft)
                }
                Toggle(isOn: $prefs.pauseWhenIdle) {
                    Text("When you step away")
                    Text("If you've been gone longer than a break, Eyezen counts it as one and starts fresh.")
                        .foregroundStyle(.soft)
                }
                if prefs.pauseWhenIdle {
                    StepperRow(title: "Away after", value: $prefs.idleMinutes, range: 1...30) { "\($0) min without input" }
                        .padding(.leading, 12)
                }
                Toggle("When the screen is locked or asleep", isOn: $prefs.pauseWhenLocked)
                Toggle(isOn: $prefs.pauseForGames) {
                    Text("Games")
                    Text("Any app that the App Store lists as a game, fullscreen or windowed.")
                        .foregroundStyle(.soft)
                }
                Toggle(isOn: $prefs.pauseForFullscreen) {
                    Text("Fullscreen apps")
                    Text("Presentations and fullscreen video.")
                        .foregroundStyle(.soft)
                }
            } header: {
                Text("Pause automatically")
            }

            Section {
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: "moon.circle.fill")
                        .font(.system(size: 22))
                        .foregroundStyle(Theme.accent)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Pause breaks or switch rhythm per Focus")
                        Text("In System Settings › Focus, choose a Focus, then Add Filter › Eyezen. For example, pause breaks during Gaming, or use Deep Work while Work is on.")
                            .font(.callout)
                            .foregroundStyle(.soft)
                            .fixedSize(horizontal: false, vertical: true)
                        if model.isFocusFilterActive {
                            Label("A Focus filter is active right now.", systemImage: "checkmark.circle.fill")
                                .font(.callout)
                                .foregroundStyle(Theme.accent)
                        }
                    }
                    Spacer()
                    Button("Open Focus Settings…") { Permissions.openFocusSettings() }
                }
            } header: {
                ProSectionHeader(title: "Focus filters")
            } footer: {
                if !prefs.proUnlocked { Text("Focus filters stay set up, and work again with Eyezen Pro.").foregroundStyle(.soft) }
            }

            Section {
                AppListEditor(bundleIDs: $prefs.focusAppBundleIDs, addTitle: "Add app…")
            } header: {
                Text("Focus apps")
            } footer: {
                Text("Breaks wait while one of these apps is in front, such as Keynote.")
                    .foregroundStyle(.soft)
            }

            Section {
                Group {
                    Toggle("Pause on weekends", isOn: $prefs.skipWeekends)
                    Toggle("Only during working hours", isOn: $prefs.workingHoursEnabled)
                    if prefs.workingHoursEnabled {
                        HStack {
                            Picker("From", selection: $prefs.workStartHour) {
                                ForEach(0..<24, id: \.self) { Text(hourLabel($0)).tag($0) }
                            }
                            Picker("to", selection: $prefs.workEndHour) {
                                ForEach(0..<24, id: \.self) { Text(hourLabel($0)).tag($0) }
                            }
                        }
                        .padding(.leading, 12)
                    }
                }
                .disabled(!prefs.proUnlocked)
            } header: {
                ProSectionHeader(title: "Schedule")
            } footer: {
                if !prefs.proUnlocked { Text("Your schedule is kept, and applies again with Eyezen Pro.").foregroundStyle(.soft) }
            }
        }
        .formStyle(.grouped)
    }

    private func hourLabel(_ hour: Int) -> String {
        var components = DateComponents()
        components.hour = hour
        return (Calendar.current.date(from: components) ?? .now).formatted(.dateTime.hour())
    }
}

// MARK: - Activity

struct ActivityPane: View {
    @Environment(AppModel.self) private var model
    @State private var accessibility = Permissions.accessibilityGranted
    @State private var browserStatus: [(id: String, name: String, status: AutomationPermission)] = []
    @State private var confirmDelete = false
    @State private var exportError: String?

    var body: some View {
        @Bindable var prefs = model.prefs
        Form {
            Section {
                Toggle(isOn: $prefs.trackingEnabled) {
                    Text("Record activity")
                    Text("Which apps have your attention, so you can see where your focus goes.")
                        .foregroundStyle(.soft)
                }
            } footer: {
                Text("Stored only on this Mac. Never uploaded.")
                    .foregroundStyle(.soft)
            }

            Section("Details") {
                Toggle(isOn: $prefs.trackBrowserTabs) {
                    Text("Browser tabs")
                    Text("The site you're on, in any browser: Safari, Chrome, Firefox, Arc, Brave, Comet and the rest.")
                        .foregroundStyle(.soft)
                }
                if prefs.trackBrowserTabs, !browserStatus.isEmpty {
                    ForEach(browserStatus, id: \.id) { browser in
                        HStack {
                            AppIcon(bundleID: browser.id, size: 16)
                            Text(browser.name)
                            Spacer()
                            browserBadge(browser.id, browser.status)
                        }
                        .padding(.leading, 12)
                    }
                }
                Toggle(isOn: $prefs.storeFullURLs) {
                    Text("Keep full page addresses")
                    Text("Off: only the domain (github.com) is saved.")
                        .foregroundStyle(.soft)
                }
                Toggle(isOn: $prefs.showSiteIcons) {
                    Text("Site icons")
                    Text("Each site's icon, fetched once from the site itself and kept on this Mac. Nothing else is sent.")
                        .foregroundStyle(.soft)
                }
                Toggle(isOn: $prefs.trackWindowTitles) {
                    Text("Window and tab titles")
                    Text(accessibility ? "Editors, terminals and documents show what you worked on."
                                       : "Outside browsers, this needs \(Permissions.accessibilityName).")
                        .foregroundStyle(.soft)
                }
                if prefs.trackWindowTitles, !accessibility {
                    VStack(alignment: .leading, spacing: 6) {
                        if let steps = Permissions.accessibilitySteps {
                            Text(steps).font(.caption).foregroundStyle(.soft)
                        }
                        Button(Permissions.accessibilitySteps == nil ? "Grant Accessibility…" : "Open Settings") { Permissions.askForAccessibility() }
                    }
                    .padding(.leading, 12)
                }
                if model.claude.isAvailable {
                    Toggle(isOn: $prefs.trackClaudeCode) {
                        Text("Claude Code sessions")
                        Text("Reads session titles and projects from ~/.claude on this Mac.")
                            .foregroundStyle(.soft)
                    }
                }
            }

            Section {
                AppListEditor(bundleIDs: $prefs.excludedBundleIDs, addTitle: "Exclude an app…")
            } header: {
                Text("Never record")
            }

            Section {
                Picker("Keep history for", selection: $prefs.retentionDays) {
                    Text("30 days").tag(30)
                    Text("90 days").tag(90)
                    Text("1 year").tag(365)
                    Text("Forever").tag(36_500)
                }
                HStack {
                    Button("Export CSV…") { exportCSV() }
                        .disabled(!prefs.proUnlocked)
                    Button("Export JSON…") { exportJSON() }
                        .disabled(!prefs.proUnlocked)
                    ProBadge()
                    Spacer()
                    Button("Delete activity…", role: .destructive) { confirmDelete = true }
                }
                if let exportError {
                    Text(exportError).font(.caption).foregroundStyle(.red)
                }
            } header: {
                Text("Your data")
            } footer: {
                Text("Each finished day is also kept as a day print, the hour-by-hour picture on the Your Year page, after its history is cleared. Deleting activity deletes the prints too.")
                    .foregroundStyle(.soft)
            }
        }
        .formStyle(.grouped)
        .confirmationDialog("Delete all recorded activity?", isPresented: $confirmDelete) {
            Button("Delete", role: .destructive) {
                model.tracker.deleteAll()
                model.prints.deleteAll()
            }
        } message: {
            Text("Your day prints are deleted too; break statistics are kept. This can't be undone.")
        }
        .task {
            while !Task.isCancelled {
                refresh()
                try? await Task.sleep(for: .seconds(2))
            }
        }
    }

    @ViewBuilder
    private func browserBadge(_ id: String, _ status: AutomationPermission) -> some View {
        switch status {
        case .granted:
            Text("Allowed").font(.caption).foregroundStyle(.soft)
        case .denied:
            Button("Allow in Settings…") { Permissions.openAutomationSettings() }.controlSize(.small)
        case .notDetermined:
            Button("Allow…") {
                Task.detached { _ = BrowserTabReader.permission(for: id, ask: true) }
            }
            .controlSize(.small)
        case .notRunning, .unknown:
            Text("Asks when first used").font(.caption).foregroundStyle(.faint)
        }
    }

    private func refresh() {
        accessibility = Permissions.accessibilityGranted
        let running = NSWorkspace.shared.runningApplications.compactMap { app -> (String, String)? in
            guard let id = app.bundleIdentifier, let family = AppCatalog.browserFamily(id), family != .accessibility else { return nil }
            return (id, app.localizedName ?? id)
        }
        browserStatus = running.map { (id: $0.0, name: $0.1, status: BrowserTabReader.permission(for: $0.0, ask: false)) }
            .sorted { $0.name < $1.name }
        if browserStatus.contains(where: { $0.status == .granted }) { model.tracker.browser.resetDenials() }
    }

    private func exportCSV() {
        save(name: "eyezen-stats.csv", type: .commaSeparatedText) { Data(model.stats.exportCSV().utf8) }
    }

    private func exportJSON() {
        save(name: "eyezen-export.json", type: .json) {
            var records: [SegmentRecord] = []
            let calendar = Calendar.current
            for offset in 0..<min(model.prefs.retentionDays, 365) {
                guard let day = calendar.date(byAdding: .day, value: -offset, to: .now) else { continue }
                records.append(contentsOf: model.tracker.records(on: day))
            }
            return try model.stats.exportJSON(activity: records.sorted { $0.start < $1.start })
        }
    }

    private func save(name: String, type: UTType, data: () throws -> Data) {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = name
        panel.allowedContentTypes = [type]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try data().write(to: url, options: .atomic)
            exportError = nil
        } catch {
            exportError = "Export failed: \(error.localizedDescription)"
        }
    }
}
