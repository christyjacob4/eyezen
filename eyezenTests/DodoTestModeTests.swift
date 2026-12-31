import Foundation
import Testing
@testable import eyezen

/// The app's own license code against Dodo's test mode, with a key from a real test purchase. Off
/// unless a key is given, as it needs the network:
///
///   TEST_RUNNER_EYEZEN_TEST_KEY=… TEST_RUNNER_EYEZEN_TEST_STEP=activate xcodebuild test …
///
/// `activate` uses the key up on this Mac; refund the purchase in Dodo and run `refunded` to check
/// that Pro locks again.
@MainActor
@Suite("Dodo test mode", .enabled(if: ProcessInfo.processInfo.environment["EYEZEN_TEST_KEY"] != nil))
struct DodoTestModeTests {
    private nonisolated static let environment = ProcessInfo.processInfo.environment
    private var key: String { Self.environment["EYEZEN_TEST_KEY"] ?? "" }

    /// Kept between the two steps, and apart from anyone's real settings.
    private func manager(_ suite: String) -> LicenseManager {
        let defaults = UserDefaults(suiteName: suite)!
        // Long past the free week, so only a license can unlock Pro.
        defaults.set(Date.now.addingTimeInterval(-60 * 86_400), forKey: "proFirstLaunch")
        return LicenseManager(prefs: Preferences(defaults: defaults), defaults: defaults)
    }

    @Test(.enabled(if: environment["EYEZEN_TEST_STEP"] == "activate"))
    func aPurchasedKeyUnlocksProOnOneMac() async throws {
        #expect(ProStore.licenseAPI.host() == "test.dodopayments.com")
        let mac = manager("eyezen.tests.dodo")
        #expect(mac.access == .free)
        try await mac.activate(key: "  \(key)\n")
        #expect(mac.access == .licensed)
        await mac.revalidate()
        #expect(mac.access == .licensed)
        // It's still there after a relaunch.
        #expect(manager("eyezen.tests.dodo").access == .licensed)

        let second = manager("eyezen.tests.dodo.second")
        await #expect(throws: DodoLicenseClient.Failure.inUse) { try await second.activate(key: key) }
        await #expect(throws: DodoLicenseClient.Failure.unknownKey) { try await second.activate(key: "not-a-key") }
        #expect(second.access == .free)
    }

    @Test(.enabled(if: environment["EYEZEN_TEST_STEP"] == "refunded"))
    func aRefundLocksProAgain() async throws {
        let mac = manager("eyezen.tests.dodo")
        #expect(mac.access == .licensed)
        await mac.revalidate()
        #expect(mac.access == .free)
        #expect(mac.notice != nil)
        for suite in ["eyezen.tests.dodo", "eyezen.tests.dodo.second"] { UserDefaults().removePersistentDomain(forName: suite) }
    }
}
