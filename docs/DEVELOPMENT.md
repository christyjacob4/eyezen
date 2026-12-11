# Developing Eyezen

Requirements: Xcode 26 or later and macOS 26. CI builds with Xcode 26.6 (Swift 6.3), so changes must compile there too.

The [license](../LICENSE) lets you build Eyezen only to test a change you plan to submit as a pull request.

```bash
open eyezen.xcodeproj          # then ⌘R

# or from the command line
xcodebuild -project eyezen.xcodeproj -scheme eyezen -destination 'platform=macOS' build
xcodebuild -project eyezen.xcodeproj -scheme eyezen -destination 'platform=macOS' test
```

The project uses Swift 6 language mode with complete concurrency checking, `MainActor` default isolation and Approachable Concurrency. State is `@Observable`; there is no Combine.

## Demo mode (Debug builds)

Launch with `-EyezenDemo <screen>` to open a screen with sample data. It uses an in-memory store, a throwaway defaults suite and fake Claude Code transcripts, so your real data is never touched.

```bash
APP=path/to/Debug/eyezen.app/Contents/MacOS/eyezen
"$APP" -EyezenDemo dashboard            # also: activity, year, breaks, exercises, panel, break, longbreak, settings, onboarding, move
"$APP" -EyezenDemo settings -EyezenSettingsPane timer  # Settings open in the dashboard, at a pane
"$APP" -EyezenDemo panel -EyezenAppearance dark
"$APP" -EyezenDemo activity -EyezenWindowWidth 1280 -EyezenWindowHeight 1500   # resize the window, e.g. for snapshots
"$APP" -EyezenDemo onboarding -EyezenOnboardingStep 3      # open onboarding at a step (0–6)
"$APP" -EyezenDemo install -EyezenDMGBackground "$PWD/Config/dmg/background.tiff"   # preview of the DMG window
"$APP" -EyezenDemo panel                                    # the menu bar panel, opened from the item and kept open, mid-countdown
"$APP" -EyezenDemo menubarrender -EyezenSnapshot /tmp/item  # the menu bar item in each state, as PNGs, no screen needed
"$APP" -EyezenDemo panelprobe 2>&1 | grep probe             # clicks Pause in the open panel from inside the app; says whether it took
"$APP" -EyezenDemo siteicons                                # the Sites list's rows with real site icons, light and dark
"$APP" -EyezenDemo activity -EyezenDemoStore /tmp/copy/Eyezen.store  # look at a COPY of a real store (sqlite3 ... ".backup"), never the live one
"$APP" -EyezenDemo medalrender -EyezenSnapshot /tmp/medals  # every award medal (light and dark), the showcase and a detail, as PNGs
"$APP" -EyezenDemo sharecard -EyezenSnapshot /tmp/cards -EyezenSnapshotDelay 20  # the Focus Card and the last week's day prints, as PNGs
```

To try *Move to Applications* without touching `/Applications`, run the app from any disk image with `-EyezenApplicationsDir /tmp/apps`.

## Layout

```
eyezen/
  App/          EyezenApp (scenes), AppModel (wiring), DemoMode (debug only)
  Core/         FocusEngine (timer state machine), FocusMode, Exercises + BreakPlanner, Preferences
  Activity/     ActivityTracker, AppCatalog, browser/window readers, Claude Code transcript parser, insights
  System/       SmartPauseMonitor, camera/mic/idle probes, notifications, hotkeys, media, login item
  Data/         SwiftData models, StatsStore
  Intents/      App Intents for the Shortcuts app
  UI/           Menu bar, break overlay + exercise guides, dashboard, settings, onboarding
eyezenTests/    Swift Testing suites (engine, planner, insights, Claude Code parser, stats, preferences)
website/        Landing page (Next.js) — see website/README.md
Config/         Entitlements, icon generator, DMG background + dmgbuild settings, package.sh, make_cask.sh
```

The focus engine has no AppKit dependencies and takes an injectable clock, so the timer logic (long breaks, snoozes, natural breaks, idle rewind, post-call grace) is unit-tested directly.

To regenerate the app icon: `swift Config/make_icon.swift eyezen/Assets.xcassets/AppIcon.appiconset`.

## Building the DMG

```bash
pip install dmgbuild==2.0.0
Config/package.sh 1.0.0          # → build/Eyezen.dmg
```

`package.sh` archives a Release build, signs it, and lays out the disk image with [dmgbuild](https://github.com/dmgbuild/dmgbuild) (no Finder scripting, so it runs headless). The window art comes from `Config/dmg/make_background.swift`. Set `DEVELOPER_ID` to sign for distribution, plus `NOTARY_PROFILE` (or `APPLE_ID`, `APPLE_TEAM_ID`, `APPLE_APP_PASSWORD`) to notarize; without them the build is ad-hoc signed.

## Releasing

Publishing a GitHub release tagged `vX.Y.Z` runs `.github/workflows/release.yml`. It builds `Eyezen.dmg` with `package.sh`, attaches it to the release, and writes the cask (`Config/make_cask.sh`) to [`christyjacob4/homebrew-eyezen`](https://github.com/christyjacob4/homebrew-eyezen). Running the workflow by hand builds a DMG as an artifact without publishing anything.

Repository secrets:

| Secret | Needed for |
|---|---|
| `HOMEBREW_TAP_DEPLOY_KEY` | Pushing the cask to the tap: the private half of an SSH deploy key with write access to `homebrew-eyezen` only. Without it the cask step is skipped with a warning. |
| `DEVELOPER_ID_P12`, `DEVELOPER_ID_P12_PASSWORD` | Optional. A base64 Developer ID Application certificate; without it builds are ad-hoc signed. |
| `APPLE_ID`, `APPLE_TEAM_ID`, `APPLE_APP_PASSWORD` | Optional. Notarization. Once builds are notarized, the cask drops its Gatekeeper caveat. |

Pull requests run the app's tests, a DMG packaging smoke test, and the website's lint and build.
