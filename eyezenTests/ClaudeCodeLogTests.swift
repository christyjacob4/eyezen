import Foundation
import Testing
@testable import eyezen

@Suite("Claude Code transcripts")
struct ClaudeCodeLogTests {
    private let base = Date(timeIntervalSince1970: 1_795_000_000) // fixed reference

    private func stamp(_ offset: TimeInterval) -> String {
        base.addingTimeInterval(offset).formatted(Date.ISO8601FormatStyle(includingFractionalSeconds: true))
    }

    private func line(_ object: [String: Any]) -> String {
        String(data: try! JSONSerialization.data(withJSONObject: object), encoding: .utf8)!
    }

    private func transcript(_ lines: [[String: Any]]) -> Data {
        Data(lines.map(line).joined(separator: "\n").utf8)
    }

    private func user(_ offset: TimeInterval, _ content: Any, sidechain: Bool = false) -> [String: Any] {
        ["type": "user", "timestamp": stamp(offset), "cwd": "/Users/me/code/eyezen", "gitBranch": "main",
         "sessionId": "abc-123", "isSidechain": sidechain, "message": ["role": "user", "content": content]]
    }

    private func assistant(_ offset: TimeInterval) -> [String: Any] {
        ["type": "assistant", "timestamp": stamp(offset), "cwd": "/Users/me/code/eyezen", "sessionId": "abc-123",
         "message": ["role": "assistant", "content": [["type": "text", "text": "On it."]]]]
    }

    @Test func readsTitleProjectPromptsAndActiveTime() throws {
        let data = transcript([
            ["type": "permission-mode", "permissionMode": "default", "sessionId": "abc-123"],
            user(0, "Redesign the menu bar popover"),
            assistant(30),
            user(60, [["type": "tool_result", "content": "ok"]]),
            assistant(90),
            ["type": "ai-title", "aiTitle": "Menu bar redesign", "sessionId": "abc-123"],
            user(30 * 60, "<command-name>/clear</command-name>"),
            user(30 * 60 + 10, "Now add tests"),
            assistant(30 * 60 + 70),
        ])
        let session = try #require(ClaudeCodeLog.parse(data: data, fallbackID: "file", from: .distantPast, to: .distantFuture))

        #expect(session.id == "abc-123")
        #expect(session.title == "Menu bar redesign")
        #expect(session.projectName == "eyezen")
        #expect(session.gitBranch == "main")
        #expect(session.promptCount == 2) // tool results and slash commands don't count
        #expect(session.firstActivity == base)
        #expect(session.lastActivity == base.addingTimeInterval(30 * 60 + 70))
        // 90 s before the half-hour gap, 70 s after it.
        #expect(session.activeDuration == 160)
    }

    @Test func fallsBackToFirstPromptWhenUntitled() throws {
        let data = transcript([
            user(0, "Fix the flaky timer test\nIt fails on CI about 1 in 10 runs"),
            assistant(20),
        ])
        let session = try #require(ClaudeCodeLog.parse(data: data, fallbackID: "f", from: .distantPast, to: .distantFuture))
        #expect(session.title == "Fix the flaky timer test")
    }

    @Test func usesSummaryFromOlderVersions() throws {
        let data = transcript([
            ["type": "summary", "summary": "Set up CI", "leafUuid": "x"],
            user(0, "hello"),
        ])
        let session = try #require(ClaudeCodeLog.parse(data: data, fallbackID: "f", from: .distantPast, to: .distantFuture))
        #expect(session.title == "Set up CI")
    }

    @Test func onlyCountsActivityInsideTheWindow() throws {
        let data = transcript([user(0, "yesterday"), user(86_400, "today"), assistant(86_460)])
        let session = try #require(ClaudeCodeLog.parse(data: data, fallbackID: "f",
                                                       from: base.addingTimeInterval(80_000), to: .distantFuture))
        #expect(session.promptCount == 1)
        #expect(session.firstActivity == base.addingTimeInterval(86_400))
    }

    @Test func returnsNilWithoutMessagesInWindow() {
        let data = transcript([user(0, "old")])
        #expect(ClaudeCodeLog.parse(data: data, fallbackID: "f", from: base.addingTimeInterval(10), to: .distantFuture) == nil)
    }

    @Test func toleratesGarbageLines() throws {
        var data = Data("not json\n{\"type\":\n".utf8)
        data.append(transcript([user(0, "still works")]))
        let session = try #require(ClaudeCodeLog.parse(data: data, fallbackID: "f", from: .distantPast, to: .distantFuture))
        #expect(session.title == "still works")
        #expect(session.id == "abc-123")
    }

    @Test func scansProjectFoldersOnDisk() async throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "eyezen-claude-\(UUID().uuidString)")
        let project = root.appending(path: "-Users-me-code-eyezen")
        try FileManager.default.createDirectory(at: project, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }

        let now = Date()
        func at(_ offset: TimeInterval) -> String {
            now.addingTimeInterval(offset).formatted(Date.ISO8601FormatStyle(includingFractionalSeconds: true))
        }
        let lines = [
            ["type": "user", "timestamp": at(-120), "cwd": "/Users/me/code/eyezen", "sessionId": "s1",
             "message": ["role": "user", "content": "Ship it"]],
            ["type": "ai-title", "aiTitle": "Release prep", "sessionId": "s1"],
        ].map(line).joined(separator: "\n")
        try Data(lines.utf8).write(to: project.appending(path: "s1.jsonl"))

        let sessions = await ClaudeCodeLog.sessions(root: root, from: now.addingTimeInterval(-3600), to: now.addingTimeInterval(60))
        #expect(sessions.map(\.title) == ["Release prep"])

        let live = await ClaudeCodeLog.liveSession(root: root, now: now, window: 300)
        #expect(live?.projectName == "eyezen")
    }

    @Test func aGrowingTranscriptIsReadOnlyWhereItGrew() async throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: "eyezen-index-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let file = folder.appending(path: "s.jsonl")
        let index = ClaudeTranscriptIndex()

        try Data((line(user(0, "First")) + "\n").utf8).write(to: file)
        #expect(await index.digest(of: file)?.events.count == 1)

        // Claude Code appends; a half-written line waits until it's whole.
        let handle = try FileHandle(forWritingTo: file)
        try handle.seekToEnd()
        try handle.write(contentsOf: Data((line(assistant(30)) + "\n" + "{\"type\":\"us").utf8))
        try handle.close()
        let grown = try #require(await index.digest(of: file))
        #expect(grown.events.count == 2)
        #expect(grown.session(from: .distantPast, to: .distantFuture, fallbackID: "s")?.promptCount == 1)

        // Rewritten shorter: read again from the start.
        try Data((line(user(60, "Again")) + "\n").utf8).write(to: file)
        let rewritten = try #require(await index.digest(of: file))
        #expect(rewritten.events.count == 1)
        #expect(rewritten.session(from: .distantPast, to: .distantFuture, fallbackID: "s")?.title == "Again")
    }
}
