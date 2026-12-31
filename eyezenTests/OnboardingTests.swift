import AppKit
import SwiftUI
import Testing
@testable import eyezen

@MainActor
@Suite("Welcome")
struct OnboardingTests {
    private func makeModel(_ defaults: UserDefaults = UserDefaults(suiteName: "eyezen.tests.\(UUID().uuidString)")!) -> AppModel {
        AppModel(container: SharedModelContainer.make(inMemory: true), defaults: defaults,
                 claudeRoot: FileManager.default.temporaryDirectory.appending(path: UUID().uuidString))
    }

    /// Presses keys in the welcome one after another, as someone would, and says where each left it.
    private func press(_ keys: [Key], from step: OnboardingStep = .welcome, pause: Duration = .milliseconds(700)) async throws -> [OnboardingStep] {
        let path = OnboardingPath(step: step)
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 780, height: 560), styleMask: [.titled], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: OnboardingView(path: path).environment(makeModel()))
        window.makeKeyAndOrderFront(nil)
        window.layoutIfNeeded()
        defer { window.close() }
        var places: [OnboardingStep] = []
        for key in keys {
            try await Task.sleep(for: pause)
            let event = try #require(NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: window.windowNumber, context: nil,
                                                      characters: key.characters, charactersIgnoringModifiers: key.characters, isARepeat: false, keyCode: key.code))
            // Through the app's own queue, so whatever has the focus gets its say, as it does with a real key.
            NSApp.postEvent(event, atStart: false)
            try await Task.sleep(for: .milliseconds(40))
            places.append(path.step)
        }
        return places
    }

    private struct Key {
        let code: UInt16, characters: String
        static let left = Key(code: 123, characters: "\u{F702}"), right = Key(code: 124, characters: "\u{F703}"), enter = Key(code: 36, characters: "\r")
    }

    @Test func theArrowKeysGoAllTheWayThereAndBack() async throws {
        let there: [OnboardingStep] = [.menuBar, .breaks, .yourDay, .yourDay], back: [OnboardingStep] = [.breaks, .menuBar, .welcome, .welcome]
        #expect(OnboardingStep.allCases.count == 4)
        #expect(try await press(Array(repeating: .right, count: 4) + Array(repeating: .left, count: 4)) == there + back)
        // And in a hurry, before each step has settled.
        #expect(try await press(Array(repeating: .right, count: 4) + Array(repeating: .left, count: 4), pause: .milliseconds(60)) == there + back)
    }

    @Test func enterDoesNothing() async throws {
        for step in OnboardingStep.allCases { #expect(try await press([.enter], from: step) == [step]) }
    }

    /// Nothing in it changes a setting, and it only comes back when there's something new in it.
    @Test func finishingOnlyMarksItSeen() {
        let name = "eyezen.tests.\(UUID().uuidString)", defaults = UserDefaults(suiteName: name)!
        let model = makeModel(defaults)
        #expect(model.prefs.needsOnboarding)
        let before = defaults.persistentDomain(forName: name) ?? [:]
        model.completeOnboarding()
        #expect(!model.prefs.needsOnboarding)
        let changed = (defaults.persistentDomain(forName: name) ?? [:]).keys.filter { before[$0] == nil }
        #expect(changed == [Preferences.Key.onboardingVersion.rawValue])
    }
}
