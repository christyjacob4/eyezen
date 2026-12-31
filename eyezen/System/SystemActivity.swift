import AppKit
import CoreAudio
import CoreGraphics
import CoreMediaIO

/// Low-level, permission-free probes of what the Mac is doing.
enum SystemActivity {
    /// Whether nobody can be using the Mac right now, read fresh rather than from
    /// notifications, which don't always come in pairs.
    nonisolated struct AwayState: Equatable, Sendable {
        var screenLocked = false
        var displaysAsleep = false
        var sessionInactive = false
    }

    static func awayState() -> AwayState {
        let session = CGSessionCopyCurrentDictionary() as? [String: Any] ?? [:]
        return AwayState(
            screenLocked: session["CGSSessionScreenIsLocked"] as? Bool ?? false,
            displaysAsleep: CGDisplayIsAsleep(CGMainDisplayID()) != 0,
            sessionInactive: !(session[kCGSessionOnConsoleKey as String] as? Bool ?? true)
        )
    }

    /// Seconds since the last keyboard, mouse or trackpad input.
    static func idleSeconds() -> TimeInterval {
        // ~0 is kCGAnyInputEventType.
        guard let anyInput = CGEventType(rawValue: ~0) else { return 0 }
        return CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: anyInput)
    }

    // MARK: Camera

    /// True when any camera is streaming to any app. Uses CoreMediaIO, so it
    /// needs no camera permission and never turns the camera on.
    static func isCameraInUse() -> Bool {
        var address = CMIOObjectPropertyAddress(
            mSelector: CMIOObjectPropertySelector(kCMIOHardwarePropertyDevices),
            mScope: CMIOObjectPropertyScope(kCMIOObjectPropertyScopeGlobal),
            mElement: CMIOObjectPropertyElement(kCMIOObjectPropertyElementMain)
        )
        let system = CMIOObjectID(kCMIOObjectSystemObject)
        var size: UInt32 = 0
        guard CMIOObjectGetPropertyDataSize(system, &address, 0, nil, &size) == noErr, size > 0 else { return false }
        var devices = [CMIOObjectID](repeating: 0, count: Int(size) / MemoryLayout<CMIOObjectID>.size)
        var used: UInt32 = 0
        guard CMIOObjectGetPropertyData(system, &address, 0, nil, size, &used, &devices) == noErr else { return false }

        for device in devices {
            var runningAddress = CMIOObjectPropertyAddress(
                mSelector: CMIOObjectPropertySelector(kCMIODevicePropertyDeviceIsRunningSomewhere),
                mScope: CMIOObjectPropertyScope(kCMIOObjectPropertyScopeGlobal),
                mElement: CMIOObjectPropertyElement(kCMIOObjectPropertyElementMain)
            )
            var running: UInt32 = 0
            var runningUsed: UInt32 = 0
            let status = CMIOObjectGetPropertyData(device, &runningAddress, 0, nil,
                                                   UInt32(MemoryLayout<UInt32>.size), &runningUsed, &running)
            if status == noErr, running != 0 { return true }
        }
        return false
    }

    // MARK: Audio

    /// True when some other app is capturing audio input (calls, recordings).
    ///
    /// Uses per-process input state (macOS 14.2+), because device-level "running"
    /// flags are also set by plain playback on headsets that have a microphone.
    static func isMicrophoneInUse() -> Bool {
        let processes = audioProcesses()
        if !processes.isEmpty {
            let me = getpid()
            return processes.contains { process in
                uint32(process, kAudioProcessPropertyIsRunningInput) != 0
                    && pid(of: process) != me
            }
        }
        // Fallback: input-only physical devices, where "running" can only mean capture.
        return audioDevices().contains { device in
            hasStreams(device, scope: kAudioObjectPropertyScopeInput)
                && !hasStreams(device, scope: kAudioObjectPropertyScopeOutput)
                && !isVirtual(device)
                && isRunningSomewhere(device)
        }
    }

    private static func audioProcesses() -> [AudioObjectID] {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyProcessObjectList,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        let system = AudioObjectID(kAudioObjectSystemObject)
        var size: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(system, &address, 0, nil, &size) == noErr, size > 0 else { return [] }
        var processes = [AudioObjectID](repeating: 0, count: Int(size) / MemoryLayout<AudioObjectID>.size)
        guard AudioObjectGetPropertyData(system, &address, 0, nil, &size, &processes) == noErr else { return [] }
        return processes
    }

    private static func uint32(_ object: AudioObjectID, _ selector: AudioObjectPropertySelector) -> UInt32 {
        var address = AudioObjectPropertyAddress(
            mSelector: selector, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        var value: UInt32 = 0
        var size = UInt32(MemoryLayout<UInt32>.size)
        return AudioObjectGetPropertyData(object, &address, 0, nil, &size, &value) == noErr ? value : 0
    }

    private static func pid(of process: AudioObjectID) -> pid_t {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioProcessPropertyPID, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        var value: pid_t = -1
        var size = UInt32(MemoryLayout<pid_t>.size)
        return AudioObjectGetPropertyData(process, &address, 0, nil, &size, &value) == noErr ? value : -1
    }

    /// True when the default output device is playing audio for some app.
    static func isAudioPlaying() -> Bool {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var device = AudioObjectID(0)
        var size = UInt32(MemoryLayout<AudioObjectID>.size)
        guard AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, &device) == noErr
        else { return false }
        return isRunningSomewhere(device) && othersAreHeard()
    }

    /// Whether an app other than Eyezen is sending out sound.
    private static func othersAreHeard() -> Bool {
        func address(_ selector: AudioObjectPropertySelector) -> AudioObjectPropertyAddress {
            AudioObjectPropertyAddress(mSelector: selector, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        }
        var list = address(kAudioHardwarePropertyProcessObjectList)
        var size = UInt32(0)
        guard AudioObjectGetPropertyDataSize(AudioObjectID(kAudioObjectSystemObject), &list, 0, nil, &size) == noErr, size > 0 else { return true }
        var processes = [AudioObjectID](repeating: 0, count: Int(size) / MemoryLayout<AudioObjectID>.size)
        guard AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &list, 0, nil, &size, &processes) == noErr else { return true }
        return processes.contains { process in
            var pid = pid_t(0), playing = UInt32(0)
            var pidAddress = address(kAudioProcessPropertyPID), outputAddress = address(kAudioProcessPropertyIsRunningOutput)
            var pidSize = UInt32(MemoryLayout<pid_t>.size), outputSize = UInt32(MemoryLayout<UInt32>.size)
            guard AudioObjectGetPropertyData(process, &pidAddress, 0, nil, &pidSize, &pid) == noErr, pid != getpid(),
                  AudioObjectGetPropertyData(process, &outputAddress, 0, nil, &outputSize, &playing) == noErr else { return false }
            return playing != 0
        }
    }

    private static func audioDevices() -> [AudioObjectID] {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDevices,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        let system = AudioObjectID(kAudioObjectSystemObject)
        var size: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(system, &address, 0, nil, &size) == noErr else { return [] }
        var devices = [AudioObjectID](repeating: 0, count: Int(size) / MemoryLayout<AudioObjectID>.size)
        guard AudioObjectGetPropertyData(system, &address, 0, nil, &size, &devices) == noErr else { return [] }
        return devices
    }

    private static func hasStreams(_ device: AudioObjectID, scope: AudioObjectPropertyScope) -> Bool {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyStreams, mScope: scope, mElement: kAudioObjectPropertyElementMain)
        var size: UInt32 = 0
        return AudioObjectGetPropertyDataSize(device, &address, 0, nil, &size) == noErr && size > 0
    }

    private static func isVirtual(_ device: AudioObjectID) -> Bool {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyTransportType,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var transport: UInt32 = 0
        var size = UInt32(MemoryLayout<UInt32>.size)
        guard AudioObjectGetPropertyData(device, &address, 0, nil, &size, &transport) == noErr else { return false }
        return transport == kAudioDeviceTransportTypeVirtual || transport == kAudioDeviceTransportTypeAggregate
    }

    private static func isRunningSomewhere(_ device: AudioObjectID) -> Bool {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyDeviceIsRunningSomewhere,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var running: UInt32 = 0
        var size = UInt32(MemoryLayout<UInt32>.size)
        return AudioObjectGetPropertyData(device, &address, 0, nil, &size, &running) == noErr && running != 0
    }

    // MARK: Apps

    private static var categoryTypes: [String: String] = [:]

    /// The App Store category an app declares in its Info.plist, cached per bundle ID.
    static func categoryType(of app: NSRunningApplication) -> String? {
        guard let bundleID = app.bundleIdentifier else { return nil }
        if let cached = categoryTypes[bundleID] { return cached.isEmpty ? nil : cached }
        let type = app.bundleURL.flatMap { Bundle(url: $0)?.object(forInfoDictionaryKey: "LSApplicationCategoryType") as? String }
        categoryTypes[bundleID] = type ?? ""
        return type
    }

    /// True when the app in front declares itself a game. Unity, Unreal and most
    /// Mac App Store games do; it catches windowed games that fullscreen detection misses.
    static func isFrontmostAppAGame() -> Bool {
        guard let app = NSWorkspace.shared.frontmostApplication else { return false }
        return AppCatalog.isGameCategory(categoryType(of: app))
    }

    // MARK: Fullscreen

    /// True when the frontmost app has a window covering an entire display
    /// (fullscreen video, presentations, games). Reads only window bounds,
    /// which needs no screen-recording permission.
    static func isFrontmostAppFullscreen() -> Bool {
        guard let pid = NSWorkspace.shared.frontmostApplication?.processIdentifier,
              let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID)
                as? [[String: Any]] else { return false }
        let screenSizes = NSScreen.screens.map(\.frame.size)
        for window in windows {
            guard (window[kCGWindowOwnerPID as String] as? pid_t) == pid,
                  (window[kCGWindowLayer as String] as? Int) == 0,
                  let boundsDict = window[kCGWindowBounds as String] as? NSDictionary,
                  let bounds = CGRect(dictionaryRepresentation: boundsDict) else { continue }
            if screenSizes.contains(where: { abs($0.width - bounds.width) < 1 && abs($0.height - bounds.height) < 1 }) {
                return true
            }
        }
        return false
    }
}
