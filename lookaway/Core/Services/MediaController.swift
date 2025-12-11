import Foundation
import Cocoa
import CoreGraphics

// MARK: - MediaRemote Framework Bindings
// These are function pointers to the private MediaRemote framework
// Used to detect and control system-wide media playback

private let bundle = CFBundleCreate(kCFAllocatorDefault, NSURL(fileURLWithPath: "/System/Library/PrivateFrameworks/MediaRemote.framework"))

// Get now playing info
private let MRMediaRemoteGetNowPlayingInfoPointer = CFBundleGetFunctionPointerForName(
    bundle, "MRMediaRemoteGetNowPlayingInfo" as CFString
)
private typealias MRMediaRemoteGetNowPlayingInfoType = @convention(c) (DispatchQueue, @escaping ([String: Any]) -> Void) -> Void
private let MRMediaRemoteGetNowPlayingInfo = unsafeBitCast(
    MRMediaRemoteGetNowPlayingInfoPointer,
    to: MRMediaRemoteGetNowPlayingInfoType.self
)

// Send command (play, pause, etc.)
private let MRMediaRemoteSendCommandPointer = CFBundleGetFunctionPointerForName(
    bundle, "MRMediaRemoteSendCommand" as CFString
)
private typealias MRMediaRemoteSendCommandType = @convention(c) (UInt32, UnsafeMutableRawPointer?) -> Bool
private let MRMediaRemoteSendCommand = unsafeBitCast(
    MRMediaRemoteSendCommandPointer,
    to: MRMediaRemoteSendCommandType.self
)

// Media Remote Commands
private enum MRCommand: UInt32 {
    case play = 0
    case pause = 1
    case togglePlayPause = 2
    case stop = 3
    case nextTrack = 4
    case previousTrack = 5
}

// Now Playing Info Keys
private let kMRMediaRemoteNowPlayingInfoPlaybackRate = "kMRMediaRemoteNowPlayingInfoPlaybackRate"

/// Controller to manage system-wide media playback (pause/resume).
/// Uses the MediaRemote framework to detect playback state and control media.
class MediaController {
    static let shared = MediaController()
    
    private var didPauseMedia = false
    
    private init() {}
    
    /// Check if any media is currently playing.
    /// - Parameter completion: Callback with true if media is playing, false otherwise
    func isMediaPlaying(completion: @escaping (Bool) -> Void) {
        MRMediaRemoteGetNowPlayingInfo(DispatchQueue.main) { info in
            // playbackRate > 0 means media is playing
            if let playbackRate = info[kMRMediaRemoteNowPlayingInfoPlaybackRate] as? Double {
                completion(playbackRate > 0)
            } else {
                completion(false)
            }
        }
    }
    
    /// Send a media command (play, pause, etc.)
    private func sendCommand(_ command: MRCommand) {
        _ = MRMediaRemoteSendCommand(command.rawValue, nil)
    }
    
    /// Pauses media playback if enabled in settings AND media is currently playing.
    /// Call this when a break starts.
    func pauseMediaForBreak() {
        // Check if setting is enabled (default to true)
        let defaults = UserDefaults.standard
        let shouldPause: Bool
        if defaults.object(forKey: StorageKeys.autoPauseMediaDuringBreak) == nil {
            shouldPause = true
        } else {
            shouldPause = defaults.bool(forKey: StorageKeys.autoPauseMediaDuringBreak)
        }
        
        guard shouldPause else {
            didPauseMedia = false
            return
        }
        
        // Check if media is actually playing before pausing
        isMediaPlaying { [weak self] isPlaying in
            guard let self = self else { return }
            
            if isPlaying {
                self.sendCommand(.pause)
                self.didPauseMedia = true
                print("MediaController: Paused media for break (was playing)")
            } else {
                self.didPauseMedia = false
                print("MediaController: No media playing, nothing to pause")
            }
        }
    }
    
    /// Resumes media playback only if we paused it.
    /// Call this when a break ends.
    func resumeMediaAfterBreak() {
        guard didPauseMedia else {
            print("MediaController: We didn't pause anything, not resuming")
            return
        }
        
        sendCommand(.play)
        didPauseMedia = false
        print("MediaController: Resumed media after break")
    }
}

