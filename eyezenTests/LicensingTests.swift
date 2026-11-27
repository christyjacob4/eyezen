import Foundation
import Testing
@testable import eyezen

@MainActor
@Suite("Eyezen Pro")
struct LicensingTests {
    private let calendar = Calendar(identifier: .gregorian)

    private func day(_ offset: Int, hour: Int = 10) -> Date {
        let start = calendar.date(from: DateComponents(year: 2026, month: 3, day: 2, hour: hour))!
        return calendar.date(byAdding: .day, value: offset, to: start)!
    }

    private func license(confirmed: Date) -> StoredLicense {
        StoredLicense(key: "KEY", instanceID: "lki_1", productID: "pdt_1", email: nil,
                      activatedAt: confirmed, lastValidatedAt: confirmed)
    }

    /// A throwaway defaults suite, removed when the test ends.
    private func withDefaults(_ body: (UserDefaults) throws -> Void) rethrows {
        let name = "eyezen.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defer { defaults.removePersistentDomain(forName: name) }
        try body(defaults)
    }

    @Test func everyoneGetsAFreeWeek() {
        let first = day(0, hour: 23)
        #expect(ProRules.access(license: nil, firstLaunch: first, now: day(0, hour: 23), calendar: calendar) == .trial(daysLeft: 7))
        #expect(ProRules.access(license: nil, firstLaunch: first, now: day(6), calendar: calendar) == .trial(daysLeft: 1))
        // The eighth day is the first without Pro.
        #expect(ProRules.access(license: nil, firstLaunch: first, now: day(7, hour: 0), calendar: calendar) == .free)
        #expect(ProRules.access(license: nil, firstLaunch: first, now: day(40), calendar: calendar) == .free)
    }

    @Test func aLicenseUnlocksProAndOutlastsAMonthOffline() {
        let first = day(0)
        let confirmed = day(10)
        #expect(ProRules.access(license: license(confirmed: confirmed), firstLaunch: first, now: day(39), calendar: calendar) == .licensed)
        // Unconfirmed for more than 30 days, it stops counting until Dodo confirms it again.
        #expect(ProRules.access(license: license(confirmed: confirmed), firstLaunch: first, now: day(41), calendar: calendar) == .free)
    }

    @Test func withoutProTheDashboardGoesBackAWeek() {
        let earliest = ProRules.earliestFreeDay(now: day(10, hour: 15), calendar: calendar)
        #expect(earliest == calendar.startOfDay(for: day(4)))
    }

    @Test func dodoAnswersBecomeClearMessages() {
        #expect(DodoLicenseClient.failure(status: 404) == .unknownKey)
        #expect(DodoLicenseClient.failure(status: 422) == .inUse)
        #expect(DodoLicenseClient.failure(status: 500) == .rejected(status: 500))
        #expect(LicenseManager.message(for: DodoLicenseClient.Failure.inUse) == "This key is already in use on another Mac.")
        #expect(ProPane.masked("ABCD-1234-EFGH-5678") == "ABCD…5678")
    }

    @Test func theFreeWeekStartsAtTheFirstLaunchAndIsRemembered() {
        withDefaults { defaults in
            let prefs = Preferences(defaults: defaults)
            let first = LicenseManager(prefs: prefs, defaults: defaults, clock: { self.day(0) })
            #expect(first.access == .trial(daysLeft: 7))
            // Launching again a week later doesn't start a new trial.
            let later = LicenseManager(prefs: prefs, defaults: defaults, clock: { self.day(8) })
            #expect(later.firstLaunch == first.firstLaunch)
            #expect(later.access == .free)
            #expect(!prefs.proUnlocked)
        }
    }

    @Test func withoutProSettingsFallBackWithoutLosingWhatYouChose() {
        withDefaults { defaults in
            let prefs = Preferences(defaults: defaults)
            prefs.mode = .custom
            prefs.customFocusMinutes = 45
            prefs.strictMode = true
            prefs.breakBackdrop = .forest
            prefs.customBreakMessage = "Look out the window"
            prefs.breakStartSound = "Ping"
            prefs.skipWeekends = true

            prefs.proUnlocked = false
            #expect(prefs.activeMode == .eyeCare)
            #expect(prefs.timerConfig == TimerConfig.preset(.eyeCare))
            #expect(!prefs.strictModeActive)
            #expect(prefs.activeBackdrop == .frosted)
            #expect(prefs.activeBreakMessage.isEmpty)
            #expect(prefs.activeBreakStartSound == Preferences.defaultBreakStartSound)
            #expect(!prefs.skipWeekendsActive)
            // The free backdrops stay yours.
            prefs.breakBackdrop = .midnight
            #expect(prefs.activeBackdrop == .midnight)

            // Unlocking brings every choice back as it was.
            prefs.breakBackdrop = .forest
            prefs.proUnlocked = true
            #expect(prefs.activeMode == .custom)
            #expect(prefs.timerConfig.focus == 45 * 60)
            #expect(prefs.strictModeActive && prefs.skipWeekendsActive)
            #expect(prefs.activeBackdrop == .forest)
            #expect(prefs.activeBreakMessage == "Look out the window")
        }
    }
}
