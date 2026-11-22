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
            }

            Section("Break screen") {
                Toggle("Show on all displays", isOn: $prefs.breakOnAllDisplays)
                Toggle(isOn: $prefs.strictMode) {
                    Text("Strict mode")
                    Text("Hide the Skip button. Snoozes still apply.")
                }
                BackdropPicker(selection: $prefs.breakBackdrop, imagePath: $prefs.breakImagePath)
                TextField("Message", text: $prefs.customBreakMessage, prompt: Text("Shown instead of the first instruction"))
            }

            Section("Sound") {
                Picker("Break starts", selection: $prefs.breakStartSound) {
                    Text("None").tag("")
                    ForEach(sounds, id: \.self) { Text($0).tag($0) }
                }
                .onChange(of: prefs.breakStartSound) { _, sound in SoundPlayer.play(sound, volume: prefs.soundVolume) }
                Picker("Break ends", selection: $prefs.breakEndSound) {
                    Text("None").tag("")
                    ForEach(sounds, id: \.self) { Text($0).tag($0) }
                }
                .onChange(of: prefs.breakEndSound) { _, sound in SoundPlayer.play(sound, volume: prefs.soundVolume) }
                HStack {
                    Image(systemName: "speaker.fill").foregroundStyle(.secondary)
                    Slider(value: $prefs.soundVolume, in: 0...1) { editing in
                        if !editing { SoundPlayer.play(prefs.breakEndSound.isEmpty ? "Tink" : prefs.breakEndSound, volume: prefs.soundVolume) }
                    }
                    Image(systemName: "speaker.wave.3.fill").foregroundStyle(.secondary)
                }
            }

            Section {
                Toggle(isOn: $prefs.pauseMediaDuringBreaks) {
                    Text("Pause music and video during breaks")
                    Text("Sends the Play/Pause key when audio is playing, and again afterwards. Needs Accessibility.")
                }
            }
        }
        .formStyle(.grouped)
        .onAppear { sounds = SoundPlayer.systemSounds }
    }
}

private struct BackdropPicker: View {
    @Binding var selection: BreakBackdrop
    @Binding var imagePath: String

    var body: some View {
        LabeledContent("Backdrop") {
            HStack(spacing: 8) {
                ForEach(BreakBackdrop.allCases) { backdrop in
                    Button {
                        if backdrop == .photo, imagePath.isEmpty || selection == .photo {
                            choosePhoto()
                        } else {
                            selection = backdrop
                        }
                    } label: {
                        swatch(backdrop)
                            .frame(width: 34, height: 24)
                            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .strokeBorder(selection == backdrop ? Theme.accent : Theme.cardStroke,
                                                  lineWidth: selection == backdrop ? 2 : 1)
                            )
                    }
                    .buttonStyle(.plain)
                    .help(backdrop.title)
                }
            }
        }
    }

    @ViewBuilder
    private func swatch(_ backdrop: BreakBackdrop) -> some View {
        switch backdrop {
        case .frosted:
            LinearGradient(colors: [.white.opacity(0.5), .gray.opacity(0.4)], startPoint: .top, endPoint: .bottom)
        case .photo:
            if let image = NSImage(contentsOfFile: imagePath) {
                Image(nsImage: image).resizable().aspectRatio(contentMode: .fill)
            } else {
                Color.primary.opacity(0.06).overlay(Image(systemName: "photo").font(.system(size: 10)).foregroundStyle(.secondary))
            }
        default:
            BreakBackdropView.gradient(for: backdrop)
        }
    }

    private func choosePhoto() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image]
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        imagePath = url.path
        selection = .photo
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
                        .foregroundStyle(.secondary)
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
                }
                Toggle(isOn: $prefs.pauseWhenIdle) {
                    Text("When you step away")
                    Text("If you've been gone longer than a break, Eyezen counts it as one and starts fresh.")
                }
                if prefs.pauseWhenIdle {
                    StepperRow(title: "Away after", value: $prefs.idleMinutes, range: 1...30) { "\($0) min without input" }
                        .padding(.leading, 12)
                }
                Toggle("When the screen is locked or asleep", isOn: $prefs.pauseWhenLocked)
                Toggle(isOn: $prefs.pauseForGames) {
                    Text("Games")
                    Text("Any app that the App Store lists as a game, fullscreen or windowed.")
                }
                Toggle(isOn: $prefs.pauseForFullscreen) {
                    Text("Fullscreen apps")
                    Text("Presentations and fullscreen video.")
                }
            } header: {
                Text("Pause automatically")
            }

            Section {
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: "moon.circle.fill")
                        .font(.system(size: 22))
                        .foregroundStyle(.indigo)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Pause breaks or switch rhythm per Focus")
                        Text("In System Settings › Focus, choose a Focus, then Add Filter › Eyezen. For example, pause breaks during Gaming, or use Deep Work while Work is on.")
                            .font(.callout)
                            .foregroundStyle(.secondary)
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
                Text("Focus filters")
            }

            Section {
                AppListEditor(bundleIDs: $prefs.focusAppBundleIDs, addTitle: "Add app…")
            } header: {
                Text("Focus apps")
            } footer: {
                Text("Breaks wait while one of these apps is in front, such as Keynote.")
            }

            Section("Schedule") {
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
                }
            } footer: {
                Text("Stored only on this Mac. Never uploaded.")
            }

            Section("Details") {
                Toggle(isOn: $prefs.trackBrowserTabs) {
                    Text("Browser tabs")
                    Text("The site you're on in Chrome, Safari, Arc, Brave, Edge, Vivaldi or Dia.")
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
                }
                Toggle(isOn: $prefs.trackWindowTitles) {
                    Text("Window and tab titles")
                    Text(accessibility ? "Editors, terminals and documents show what you worked on."
                                       : "Needs Accessibility permission for non-browser apps.")
                }
                if prefs.trackWindowTitles, !accessibility {
                    Button("Grant Accessibility…") {
                        Permissions.requestAccessibility()
                        Permissions.openAccessibilitySettings()
                    }
                    .padding(.leading, 12)
                }
                Toggle(isOn: $prefs.trackClaudeCode) {
                    Text("Claude Code sessions")
                    Text(model.claude.isAvailable ? "Reads session titles and projects from ~/.claude on this Mac."
                                                  : "Claude Code transcripts weren't found in ~/.claude.")
                }
            }

            Section {
                AppListEditor(bundleIDs: $prefs.excludedBundleIDs, addTitle: "Exclude an app…")
            } header: {
                Text("Never record")
            }

            Section("Your data") {
                Picker("Keep history for", selection: $prefs.retentionDays) {
                    Text("30 days").tag(30)
                    Text("90 days").tag(90)
                    Text("1 year").tag(365)
                    Text("Forever").tag(36_500)
                }
                HStack {
                    Button("Export CSV…") { exportCSV() }
                    Button("Export JSON…") { exportJSON() }
                    Spacer()
                    Button("Delete activity…", role: .destructive) { confirmDelete = true }
                }
                if let exportError {
                    Text(exportError).font(.caption).foregroundStyle(.red)
                }
            }
        }
        .formStyle(.grouped)
        .confirmationDialog("Delete all recorded activity?", isPresented: $confirmDelete) {
            Button("Delete", role: .destructive) { model.tracker.deleteAll() }
        } message: {
            Text("Break statistics are kept. This can't be undone.")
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
            Text("Allowed").font(.caption).foregroundStyle(.secondary)
        case .denied:
            Button("Allow in Settings…") { Permissions.openAutomationSettings() }.controlSize(.small)
        case .notDetermined:
            Button("Allow…") {
                Task.detached { _ = BrowserTabReader.permission(for: id, ask: true) }
            }
            .controlSize(.small)
        case .notRunning, .unknown:
            Text("Asks when first used").font(.caption).foregroundStyle(.tertiary)
        }
    }

    private func refresh() {
        accessibility = Permissions.accessibilityGranted
        let running = NSWorkspace.shared.runningApplications.compactMap { app -> (String, String)? in
            guard let id = app.bundleIdentifier, let family = AppCatalog.browsers[id], family != .titleOnly else { return nil }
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
