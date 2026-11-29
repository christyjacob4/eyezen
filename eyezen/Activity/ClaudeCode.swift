import Foundation
import Observation

/// A Claude Code session reconstructed from its local transcript.
nonisolated struct ClaudeSession: Identifiable, Hashable, Sendable {
    let id: String
    var title: String
    var projectPath: String
    var gitBranch: String?
    var firstActivity: Date
    var lastActivity: Date
    /// Time with messages no more than five minutes apart.
    var activeDuration: TimeInterval
    var promptCount: Int

    var projectName: String {
        let name = (projectPath as NSString).lastPathComponent
        return name.isEmpty ? "Unknown project" : name
    }
}

/// Parses Claude Code transcripts in `~/.claude/projects/<project>/<session>.jsonl`.
/// Everything is read locally; nothing is sent anywhere.
nonisolated enum ClaudeCodeLog {
    static var defaultRoot: URL {
        URL(fileURLWithPath: NSHomeDirectory()).appending(path: ".claude/projects", directoryHint: .isDirectory)
    }

    static let activityGap: TimeInterval = 5 * 60

    /// Sessions with activity in `[from, to)`, most recent first.
    @concurrent
    static func sessions(root: URL = defaultRoot, from: Date, to: Date,
                         index: ClaudeTranscriptIndex = .shared) async -> [ClaudeSession] {
        var sessions: [ClaudeSession] = []
        for file in transcriptFiles(root: root, modifiedSince: from) {
            guard let digest = await index.digest(of: file.url),
                  let session = digest.session(from: from, to: to,
                                               fallbackID: file.url.deletingPathExtension().lastPathComponent)
            else { continue }
            sessions.append(session)
        }
        return sessions.sorted { $0.lastActivity > $1.lastActivity }
    }

    /// The session written to most recently, if within `window` seconds of `now`.
    /// Reads only the tail of the transcript so it is cheap to call often.
    @concurrent
    static func liveSession(root: URL = defaultRoot, now: Date = Date(), window: TimeInterval = 120) async -> ClaudeSession? {
        guard let newest = transcriptFiles(root: root, modifiedSince: now.addingTimeInterval(-window))
            .max(by: { $0.modified < $1.modified }),
            let data = tail(of: newest.url, bytes: 256 * 1024) else { return nil }
        return parse(data: data, fallbackID: newest.url.deletingPathExtension().lastPathComponent,
                     from: .distantPast, to: .distantFuture)
    }

    struct TranscriptFile: Sendable {
        let url: URL
        let modified: Date
    }

    static func transcriptFiles(root: URL, modifiedSince: Date) -> [TranscriptFile] {
        let fm = FileManager.default
        let keys: [URLResourceKey] = [.contentModificationDateKey, .isDirectoryKey]
        guard let projects = try? fm.contentsOfDirectory(at: root, includingPropertiesForKeys: keys, options: .skipsHiddenFiles)
        else { return [] }
        var files: [TranscriptFile] = []
        for project in projects where (try? project.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true {
            guard let items = try? fm.contentsOfDirectory(at: project, includingPropertiesForKeys: keys, options: .skipsHiddenFiles)
            else { continue }
            for item in items where item.pathExtension == "jsonl" {
                guard let modified = try? item.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate,
                      modified >= modifiedSince else { continue }
                files.append(TranscriptFile(url: item, modified: modified))
            }
        }
        return files
    }

    static func tail(of url: URL, bytes: Int) -> Data? {
        guard let handle = try? FileHandle(forReadingFrom: url) else { return nil }
        defer { try? handle.close() }
        guard let size = try? handle.seekToEnd() else { return nil }
        let start = size > UInt64(bytes) ? size - UInt64(bytes) : 0
        try? handle.seek(toOffset: start)
        guard var data = try? handle.readToEnd() else { return nil }
        if start > 0, let newline = data.firstIndex(of: 0x0A) {
            data = data.subdata(in: data.index(after: newline)..<data.endIndex)
        }
        return data
    }

    // MARK: Parsing

    private struct Line: Decodable {
        var type: String?
        var timestamp: String?
        var cwd: String?
        var gitBranch: String?
        var sessionId: String?
        var aiTitle: String?
        var summary: String?
        var isSidechain: Bool?
        var message: Message?
    }

    private struct Message: Decodable {
        var role: String?
        var content: Content?
    }

    private enum Content: Decodable {
        case text(String)
        case blocks([Block])
        case other

        init(from decoder: any Decoder) throws {
            let container = try decoder.singleValueContainer()
            if let text = try? container.decode(String.self) {
                self = .text(text)
            } else if let blocks = try? container.decode([Block].self) {
                self = .blocks(blocks)
            } else {
                self = .other
            }
        }

        /// Text the human typed, ignoring tool results and injected context.
        var prompt: String? {
            let raw: String? = switch self {
            case .text(let text): text
            case .blocks(let blocks): blocks.first { $0.type == "text" }?.text
            case .other: nil
            }
            guard let trimmed = raw?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty,
                  !trimmed.hasPrefix("<"), !trimmed.hasPrefix("Caveat:") else { return nil }
            return trimmed
        }
    }

    private struct Block: Decodable {
        var type: String?
        var text: String?
    }

    static func parse(data: Data, fallbackID: String, from: Date, to: Date) -> ClaudeSession? {
        var digest = Digest()
        digest.add(lines: data)
        return digest.session(from: from, to: to, fallbackID: fallbackID)
    }

    /// What a transcript says, folded in a line at a time so a growing file can be read in
    /// pieces, and any range of days answered without reading it again.
    struct Digest: Sendable {
        struct Event: Sendable {
            let date: Date
            /// What the person typed, shortened, when the message is a prompt.
            let prompt: String?
        }

        var sessionID: String?
        var aiTitle: String?
        var summary: String?
        var cwd: String?
        var branch: String?
        var events: [Event] = []

        /// Folds in each line it can read; returns how many that was.
        @discardableResult
        mutating func add(lines data: some DataProtocol & Collection<UInt8>) -> Int {
            var read = 0
            let decoder = JSONDecoder()
            let isoFractional = Date.ISO8601FormatStyle(includingFractionalSeconds: true)
            let iso = Date.ISO8601FormatStyle()
            for lineData in data.split(separator: 0x0A, omittingEmptySubsequences: true) {
                guard let line = try? decoder.decode(Line.self, from: Data(lineData)) else { continue }
                read += 1
                if let id = line.sessionId { sessionID = sessionID ?? id }
                switch line.type {
                case "ai-title":
                    if let title = line.aiTitle, !title.isEmpty { aiTitle = title }
                case "summary":
                    if let s = line.summary, !s.isEmpty { summary = s }
                case "user", "assistant":
                    guard let stamp = line.timestamp,
                          let date = (try? isoFractional.parse(stamp)) ?? (try? iso.parse(stamp)) else { continue }
                    if let c = line.cwd, !c.isEmpty { cwd = c }
                    if let b = line.gitBranch, !b.isEmpty { branch = b }
                    let prompt = line.type == "user" && line.isSidechain != true ? line.message?.content?.prompt : nil
                    events.append(Event(date: date, prompt: prompt.map(ClaudeCodeLog.shorten)))
                default:
                    continue
                }
            }
            return read
        }

        /// The session as it stood within `[from, to)`, or nil if nothing happened in it.
        func session(from: Date, to: Date, fallbackID: String) -> ClaudeSession? {
            let inRange = events.filter { $0.date >= from && $0.date < to }
            let times = inRange.map(\.date).sorted()
            guard let first = times.first, let last = times.last else { return nil }
            var active: TimeInterval = 0
            for (a, b) in zip(times, times.dropFirst()) {
                let gap = b.timeIntervalSince(a)
                if gap <= ClaudeCodeLog.activityGap { active += gap }
            }
            let prompts = inRange.compactMap(\.prompt)
            return ClaudeSession(
                id: sessionID ?? fallbackID,
                title: aiTitle ?? summary ?? prompts.first ?? "Untitled session",
                projectPath: cwd ?? "",
                gitBranch: branch,
                firstActivity: first,
                lastActivity: last,
                activeDuration: active,
                promptCount: prompts.count
            )
        }
    }

    static func shorten(_ prompt: String) -> String {
        let oneLine = prompt.split(whereSeparator: \.isNewline).first.map(String.init) ?? prompt
        return oneLine.count > 80 ? String(oneLine.prefix(79)) + "…" : oneLine
    }
}

/// Transcripts already read, kept between refreshes. Claude Code only appends to a
/// transcript, so each refresh reads just the lines added since the last one (a file that
/// got shorter is read again from the start). Transcripts run to gigabytes; reading them
/// whole on every refresh kept the Today page from ever loading.
actor ClaudeTranscriptIndex {
    static let shared = ClaudeTranscriptIndex()

    private struct Entry {
        var offset = 0
        var digest = ClaudeCodeLog.Digest()
    }

    private var entries: [URL: Entry] = [:]

    func digest(of url: URL) -> ClaudeCodeLog.Digest? {
        guard let data = try? Data(contentsOf: url, options: .mappedIfSafe) else {
            entries[url] = nil
            return nil
        }
        var entry = entries[url] ?? Entry()
        if data.count < entry.offset { entry = Entry() }
        // Every full line; a last line without its newline counts only if it already reads
        // as a whole line, otherwise it's still being written and waits for the next refresh.
        if data.count > entry.offset, let newline = data[entry.offset...].lastIndex(of: 0x0A) {
            entry.digest.add(lines: data[entry.offset...newline])
            entry.offset = newline + 1
        }
        if data.count > entry.offset {
            var attempt = entry.digest
            if attempt.add(lines: data[entry.offset...]) > 0 {
                entry.digest = attempt
                entry.offset = data.count
            }
        }
        entries[url] = entry
        return entry.digest
    }
}

/// Keeps a fresh view of today's Claude Code sessions for the UI and the activity tracker.
@Observable
final class ClaudeCodeMonitor {
    private(set) var sessions: [ClaudeSession] = []
    private(set) var live: ClaudeSession?
    private(set) var isAvailable = false

    @ObservationIgnored private let root: URL
    @ObservationIgnored private var lastLiveCheck: Date = .distantPast
    @ObservationIgnored private var refreshTask: Task<Void, Never>?

    init(root: URL = ClaudeCodeLog.defaultRoot) {
        self.root = root
        isAvailable = FileManager.default.fileExists(atPath: root.path)
    }

    func refresh(for day: Date = Date()) async {
        let start = Calendar.current.startOfDay(for: day)
        let end = Calendar.current.date(byAdding: .day, value: 1, to: start) ?? day
        isAvailable = FileManager.default.fileExists(atPath: root.path)
        guard isAvailable else { sessions = []; return }
        sessions = await ClaudeCodeLog.sessions(root: root, from: start, to: end)
    }

    func sessions(for day: Date) async -> [ClaudeSession] {
        let start = Calendar.current.startOfDay(for: day)
        let end = Calendar.current.date(byAdding: .day, value: 1, to: start) ?? day
        return await ClaudeCodeLog.sessions(root: root, from: start, to: end)
    }

    /// The session Claude Code is writing to right now. Throttled to one disk check per 10 s.
    func liveSession() async -> ClaudeSession? {
        let now = Date()
        if now.timeIntervalSince(lastLiveCheck) < 10 { return live }
        lastLiveCheck = now
        live = isAvailable ? await ClaudeCodeLog.liveSession(root: root, now: now) : nil
        return live
    }
}
