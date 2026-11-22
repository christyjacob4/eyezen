import AppKit

/// Offers to move Eyezen into the Applications folder when it's opened from a
/// disk image or Downloads, so it survives ejecting the DMG and can open at login.
enum InstallLocation {
    enum MoveError: LocalizedError {
        case copyFailed(String)

        var errorDescription: String? {
            switch self {
            case .copyFailed(let reason): "Eyezen couldn't be copied to Applications. \(reason)"
            }
        }
    }

    private static let declinedKey = "moveToApplicationsDeclined"

    /// Where Eyezen gets installed. Debug builds can override it with `-EyezenApplicationsDir`.
    static var applicationsDirectory: URL {
        #if DEBUG
        if let path = UserDefaults.standard.string(forKey: "EyezenApplicationsDir") {
            return URL(fileURLWithPath: path, isDirectory: true)
        }
        #endif
        return URL(fileURLWithPath: "/Applications", isDirectory: true)
    }

    /// True when Eyezen should offer to move itself.
    static var shouldOfferMove: Bool {
        #if DEBUG
        // Debug builds run from DerivedData; only offer when testing the flow.
        guard UserDefaults.standard.string(forKey: "EyezenApplicationsDir") != nil else { return false }
        #endif
        guard !UserDefaults.standard.bool(forKey: declinedKey) else { return false }
        return !isInApplicationsFolder(originalBundleURL)
    }

    static func declineMove() {
        UserDefaults.standard.set(true, forKey: declinedKey)
    }

    /// `/Applications`, `~/Applications`, or a folder inside either.
    static func isInApplicationsFolder(_ url: URL) -> Bool {
        let path = url.standardizedFileURL.path
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        let folders = [applicationsDirectory.path, "/Applications", home + "/Applications"]
        return folders.contains { path.hasPrefix($0.hasSuffix("/") ? $0 : $0 + "/") }
    }

    /// Where the user actually put the app. Gatekeeper runs quarantined apps from a
    /// randomized read-only path ("App Translocation"); this undoes that.
    static var originalBundleURL: URL {
        let url = Bundle.main.bundleURL
        guard url.path.contains("/AppTranslocation/") else { return url }
        typealias Original = @convention(c) (CFURL, UnsafeMutablePointer<Unmanaged<CFError>?>?) -> Unmanaged<CFURL>?
        guard let handle = dlopen("/System/Library/Frameworks/Security.framework/Security", RTLD_LAZY),
              let symbol = dlsym(handle, "SecTranslocateCreateOriginalPathForURL") else { return url }
        let original = unsafeBitCast(symbol, to: Original.self)
        return original(url as CFURL, nil)?.takeRetainedValue() as URL? ?? url
    }

    /// Copies Eyezen into Applications, relaunches the copy and quits.
    /// The original goes to the Trash, or its disk image is ejected.
    static func moveAndRelaunch() throws {
        let fm = FileManager.default
        let source = Bundle.main.bundleURL
        let original = originalBundleURL
        let destination = applicationsDirectory.appending(path: "Eyezen.app")

        // An older copy that's still running would keep going alongside the new one.
        let me = ProcessInfo.processInfo.processIdentifier
        for app in NSRunningApplication.runningApplications(withBundleIdentifier: Bundle.main.bundleIdentifier ?? "")
        where app.processIdentifier != me {
            app.terminate()
        }

        do {
            try fm.createDirectory(at: applicationsDirectory, withIntermediateDirectories: true)
            if fm.fileExists(atPath: destination.path) {
                // An older copy: keep it recoverable rather than deleting it.
                try fm.trashItem(at: destination, resultingItemURL: nil)
            }
            try fm.copyItem(at: source, to: destination)
        } catch {
            throw MoveError.copyFailed(error.localizedDescription)
        }

        let volume = diskImageVolume(of: original)
        if volume == nil, !isInApplicationsFolder(original) {
            try? fm.trashItem(at: original, resultingItemURL: nil)
        }

        // Wait for this process to exit, open the new copy, then eject the disk image.
        let script = """
        pid="$1"; app="$2"; volume="$3"; shift 3
        while /bin/kill -0 "$pid" >/dev/null 2>&1; do /bin/sleep 0.1; done
        if [ "$#" -gt 0 ]; then /usr/bin/open -n "$app" --args "$@"; else /usr/bin/open "$app"; fi
        if [ -n "$volume" ]; then /bin/sleep 1; /usr/bin/hdiutil detach "$volume" -quiet || true; fi
        """
        var relaunchArguments: [String] = []
        #if DEBUG
        // Lets the move be tested end to end without launching a real instance.
        // Read raw: UserDefaults drops argument values that start with "-".
        let launchArguments = ProcessInfo.processInfo.arguments
        if let flag = launchArguments.firstIndex(of: "-EyezenRelaunchArguments"), flag + 1 < launchArguments.count {
            relaunchArguments = launchArguments[flag + 1].split(separator: " ").map(String.init)
        }
        #endif
        let relaunch = Process()
        relaunch.executableURL = URL(fileURLWithPath: "/bin/sh")
        relaunch.arguments = ["-c", script, "sh", String(ProcessInfo.processInfo.processIdentifier),
                              destination.path, volume?.path ?? ""] + relaunchArguments
        try relaunch.run()
        NSApp.terminate(nil)
    }

    /// The mounted volume when the app runs from a disk image, e.g. `/Volumes/Eyezen`.
    static func diskImageVolume(of url: URL) -> URL? {
        let parts = url.standardizedFileURL.pathComponents
        guard parts.count > 2, parts[1] == "Volumes" else { return nil }
        let volume = URL(fileURLWithPath: "/Volumes/\(parts[2])", isDirectory: true)
        // Disk images are read-only; a writable USB drive is left alone.
        let readOnly = (try? volume.resourceValues(forKeys: [.volumeIsReadOnlyKey]))?.volumeIsReadOnly == true
        return readOnly ? volume : nil
    }
}
