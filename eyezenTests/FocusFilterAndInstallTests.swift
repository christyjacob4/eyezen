import Foundation
import Testing
@testable import eyezen

@MainActor
@Suite("Focus filters")
struct FocusFilterTests {
    private func makeModel() -> AppModel {
        let defaults = UserDefaults(suiteName: "eyezen.tests.\(UUID().uuidString)")!
        return AppModel(container: SharedModelContainer.make(inMemory: true), defaults: defaults,
                        claudeRoot: FileManager.default.temporaryDirectory.appending(path: UUID().uuidString))
    }

    @Test func switchesRhythmAndRestoresItWhenTheFocusEnds() {
        let model = makeModel()
        #expect(model.prefs.mode == .eyeCare)

        model.applyFocusFilter(pauseBreaks: false, mode: .deepWork)
        #expect(model.prefs.mode == .deepWork)
        #expect(model.isFocusFilterActive)

        // The system calls the filter again with defaults when the Focus turns off.
        model.applyFocusFilter(pauseBreaks: false, mode: nil)
        #expect(model.prefs.mode == .eyeCare)
        #expect(!model.isFocusFilterActive)
    }

    @Test func movingBetweenFocusesKeepsTheOriginalRhythm() {
        let model = makeModel()
        model.setMode(.pomodoro)
        model.applyFocusFilter(pauseBreaks: false, mode: .deepWork)
        model.applyFocusFilter(pauseBreaks: false, mode: .eyeCare)
        model.applyFocusFilter(pauseBreaks: false, mode: nil)
        #expect(model.prefs.mode == .pomodoro)
    }

    @Test func choosingARhythmByHandWinsOverTheFilter() {
        let model = makeModel()
        model.applyFocusFilter(pauseBreaks: false, mode: .deepWork)
        model.setMode(.pomodoro)
        model.applyFocusFilter(pauseBreaks: false, mode: nil)
        #expect(model.prefs.mode == .pomodoro)
    }

    @Test func pausesBreaksUntilTheFocusEnds() {
        let model = makeModel()
        model.engine.start()
        model.applyFocusFilter(pauseBreaks: true, mode: nil)
        #expect(model.engine.isPaused)
        #expect(model.engine.primaryPauseReason == .focusFilter)

        model.applyFocusFilter(pauseBreaks: false, mode: nil)
        #expect(!model.engine.isPaused)
    }

    @Test func endingTheFocusDoesNotResumeAManualPause() {
        let model = makeModel()
        model.engine.start()
        model.engine.pause(.manual)
        model.applyFocusFilter(pauseBreaks: true, mode: nil)
        model.applyFocusFilter(pauseBreaks: false, mode: nil)
        #expect(model.engine.isPaused)
        #expect(model.engine.primaryPauseReason == .manual)
    }
}

@Suite("Games and app categories")
struct GameCategoryTests {
    @Test func recognisesEveryAppStoreGameCategory() {
        #expect(AppCatalog.isGameCategory("public.app-category.games"))
        #expect(AppCatalog.isGameCategory("public.app-category.racing-games"))
        #expect(AppCatalog.isGameCategory("PUBLIC.APP-CATEGORY.STRATEGY-GAMES"))
        #expect(!AppCatalog.isGameCategory("public.app-category.developer-tools"))
        #expect(!AppCatalog.isGameCategory("com.example.games"))
        #expect(!AppCatalog.isGameCategory(nil))
    }

    @Test func fallsBackToTheDeclaredCategory() {
        #expect(AppCatalog.category(forCategoryType: "public.app-category.developer-tools") == .coding)
        #expect(AppCatalog.category(forCategoryType: "public.app-category.puzzle-games") == .entertainment)
        #expect(AppCatalog.category(forCategoryType: "public.app-category.graphics-design") == .design)
        // Every App Store category maps somewhere; only made-up ones don't.
        #expect(AppCatalog.category(forCategoryType: "public.app-category.finance") == .planning)
        #expect(AppCatalog.category(forCategoryType: "public.app-category.utilities") == .utilities)
        #expect(AppCatalog.category(forCategoryType: "public.app-category.made-up") == nil)
        #expect(AppCatalog.category(forCategoryType: nil) == nil)
    }
}

@MainActor
@Suite("Install location")
struct InstallLocationTests {
    @Test func knowsTheApplicationsFolders() {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        #expect(InstallLocation.isInApplicationsFolder(URL(fileURLWithPath: "/Applications/Eyezen.app")))
        #expect(InstallLocation.isInApplicationsFolder(URL(fileURLWithPath: "/Applications/Utilities/Eyezen.app")))
        #expect(InstallLocation.isInApplicationsFolder(URL(fileURLWithPath: home + "/Applications/Eyezen.app")))
        #expect(!InstallLocation.isInApplicationsFolder(URL(fileURLWithPath: home + "/Downloads/Eyezen.app")))
        #expect(!InstallLocation.isInApplicationsFolder(URL(fileURLWithPath: "/Volumes/Eyezen/Eyezen.app")))
        #expect(!InstallLocation.isInApplicationsFolder(URL(fileURLWithPath: "/ApplicationsOld/Eyezen.app")))
    }

    @Test func onlyEjectsReadOnlyVolumes() {
        // The boot volume's Downloads folder is never treated as a disk image.
        let downloads = FileManager.default.homeDirectoryForCurrentUser.appending(path: "Downloads/Eyezen.app")
        #expect(InstallLocation.diskImageVolume(of: downloads) == nil)
        #expect(InstallLocation.diskImageVolume(of: URL(fileURLWithPath: "/Volumes/DoesNotExist/Eyezen.app")) == nil)
    }
}
