import Foundation
import Combine
import AppKit
import AVFoundation
import IOKit

class AutoPauseManager: ObservableObject {
    @Published var shouldPause: Bool = false
    @Published var isUserIdle: Bool = false
    @Published var currentPauseReason: String?

    private var timer: Timer?
    private var cancellables = Set<AnyCancellable>()

    init() {
        startMonitoring()
    }

    func startMonitoring() {
        // Delay the first check to avoid false positives on app launch
        DispatchQueue.main.asyncAfter(deadline: .now() + 10) { [weak self] in
            guard let self = self else { return }

            // Check every 5 seconds
            self.timer = Timer.scheduledTimer(withTimeInterval: 5.0, repeats: true) { [weak self] _ in
                self?.checkAutoPauseConditions()
            }
        }
    }

    func stopMonitoring() {
        timer?.invalidate()
        timer = nil
    }

    private func checkAutoPauseConditions() {
        var shouldAutoPause = false
        var reason: String?

        // Check if camera is in use (video calls)
        if isCameraInUse() {
            shouldAutoPause = true
            reason = "meeting"
        }

        // Check if screen is being recorded
        if isScreenRecording() {
            shouldAutoPause = true
            reason = reason ?? "screen_sharing"
        }

        // Check if any video conferencing apps are running
        if isVideoConferencingAppActive() {
            shouldAutoPause = true
            reason = reason ?? "meeting"
        }

        // Check idle state (5 min threshold)
        let idleSeconds = systemIdleTime()
        let idle = idleSeconds > 300
        if idle {
            shouldAutoPause = true
            reason = reason ?? "idle"
        }

        DispatchQueue.main.async {
            self.shouldPause = shouldAutoPause
            self.isUserIdle = idle
            self.currentPauseReason = shouldAutoPause ? reason : nil
        }
    }

    private func systemIdleTime() -> TimeInterval {
        var iterator: io_iterator_t = 0
        guard IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOHIDSystem"), &iterator) == KERN_SUCCESS else {
            return 0
        }
        defer { IOObjectRelease(iterator) }

        let entry = IOIteratorNext(iterator)
        guard entry != 0 else { return 0 }
        defer { IOObjectRelease(entry) }

        var unmanagedDict: Unmanaged<CFMutableDictionary>?
        guard IORegistryEntryCreateCFProperties(entry, &unmanagedDict, kCFAllocatorDefault, 0) == KERN_SUCCESS,
              let dict = unmanagedDict?.takeRetainedValue() as? [String: Any],
              let idleObj = dict["HIDIdleTime"] as? Int64 else {
            return 0
        }
        return TimeInterval(idleObj) / 1_000_000_000
    }

    private func isCameraInUse() -> Bool {
        let devices = AVCaptureDevice.devices()
        for device in devices {
            if device.hasMediaType(.video) || device.hasMediaType(.muxed) {
                if device.isInUseByAnotherApplication {
                    return true
                }
            }
        }
        return false
    }

    private func isScreenRecording() -> Bool {
        let screenRecordingApps = [
            "QuickTime Player",
            "OBS",
            "ScreenFlow",
            "Camtasia",
            "Loom"
        ]

        return isAnyAppRunning(screenRecordingApps)
    }

    private func isVideoConferencingAppActive() -> Bool {
        let videoApps = [
            "zoom.us",
            "Google Meet",
            "Microsoft Teams",
            "FaceTime",
            "Slack",
            "Discord",
            "Skype",
            "WebEx"
        ]

        return isAnyAppRunning(videoApps)
    }

    private func isAnyAppRunning(_ appNames: [String]) -> Bool {
        let runningApps = NSWorkspace.shared.runningApplications

        for app in runningApps {
            if let bundleId = app.bundleIdentifier,
               appNames.contains(where: { bundleId.lowercased().contains($0.lowercased()) }) {
                return true
            }
            if let appName = app.localizedName,
               appNames.contains(where: { appName.lowercased().contains($0.lowercased()) }) {
                return true
            }
        }

        return false
    }

    deinit {
        stopMonitoring()
    }
}
