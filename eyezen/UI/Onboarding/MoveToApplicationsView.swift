import SwiftUI

/// Shown on first launch from a disk image or Downloads.
struct MoveToApplicationsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismissWindow) private var dismissWindow
    @State private var moving = false
    @State private var error: String?
    @State private var travel = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var source: String {
        let original = InstallLocation.originalBundleURL
        if InstallLocation.diskImageVolume(of: original) != nil { return "the disk image" }
        if original.path.contains("/Downloads/") { return "your Downloads folder" }
        return "outside your Applications folder"
    }

    var body: some View {
        ZStack {
            AuroraBackground(intensity: 0.9)
            VStack(spacing: 0) {
                HStack(spacing: 0) {
                    Image(nsImage: NSApp.applicationIconImage)
                        .resizable()
                        .interpolation(.high)
                        .frame(width: 92, height: 92)
                        .shadow(color: .black.opacity(0.2), radius: 10, y: 5)
                        .offset(x: travel ? 10 : 0)
                    ZStack {
                        HStack(spacing: 7) {
                            ForEach(0..<5) { i in
                                Circle()
                                    .fill(Theme.accent)
                                    .frame(width: 5, height: 5)
                                    .opacity(dotOpacity(i))
                            }
                        }
                        Image(systemName: "chevron.right")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(Theme.accent)
                            .offset(x: 48)
                    }
                    .frame(width: 120)
                    Image(nsImage: NSWorkspace.shared.icon(forFile: "/Applications"))
                        .resizable()
                        .interpolation(.high)
                        .frame(width: 92, height: 92)
                        .shadow(color: .black.opacity(0.15), radius: 10, y: 5)
                }
                .padding(.top, 44)

                VStack(spacing: 10) {
                    Text("Move Eyezen to Applications?")
                        .font(.system(size: 24, weight: .semibold))
                        .tracking(-0.3)
                    Text("Eyezen is running from \(source). Move it to your Applications folder so it keeps working after you eject the disk image and can open at login.")
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .lineSpacing(2)
                        .frame(maxWidth: 400)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.top, 26)

                if let error {
                    Label(error, systemImage: "exclamationmark.triangle.fill")
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.warning)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 400)
                        .padding(.top, 12)
                }

                Spacer(minLength: 0)

                HStack(spacing: 12) {
                    Button("Not Now") {
                        InstallLocation.declineMove()
                        dismissWindow(id: WindowID.moveToApplications)
                        if model.prefs.needsOnboarding { model.openOnboarding() }
                    }
                    .buttonStyle(QuietButtonStyle())
                    .keyboardShortcut(.cancelAction)

                    OnboardingPrimaryButton(title: moving ? "Moving…" : "Move to Applications", action: move)
                        .disabled(moving)
                }
                .padding(.bottom, 30)
            }
            .padding(.horizontal, 32)
        }
        .frame(width: 520, height: 392)
        .task {
            #if DEBUG
            if UserDefaults.standard.bool(forKey: "EyezenAutoMove") {
                try? await Task.sleep(for: .seconds(1))
                move()
            }
            #endif
        }
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true)) { travel = true }
        }
    }

    private func move() {
        moving = true
        do {
            try InstallLocation.moveAndRelaunch()
        } catch {
            moving = false
            self.error = "\(error.localizedDescription) You can drag Eyezen into Applications yourself."
            NSWorkspace.shared.activateFileViewerSelecting([InstallLocation.originalBundleURL])
        }
    }

    private func dotOpacity(_ i: Int) -> Double {
        guard !reduceMotion else { return 0.6 }
        let position = travel ? Double(i) / 4 : 1 - Double(i) / 4
        return 0.25 + 0.75 * position
    }
}
