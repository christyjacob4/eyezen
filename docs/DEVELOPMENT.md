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
"$APP" -EyezenDemo dashboard -EyezenDaysAgo 5             # open the dashboard on an earlier day
"$APP" -EyezenDemo onboarding -EyezenOnboardingStep 3      # open onboarding at a step (0–6)
"$APP" -EyezenDemo install -EyezenDMGBackground "$PWD/Config/dmg/background.tiff"   # preview of the DMG window
"$APP" -EyezenDemo panel                                    # the menu bar panel in a window, mid-countdown, for snapshots
"$APP" -EyezenDemo menubarrender -EyezenSnapshot /tmp/item  # the menu bar item in each state, as PNGs, no screen needed
"$APP" -EyezenDemo insightsrender -EyezenSnapshot /tmp/item # every insight card, the same way
"$APP" -EyezenDemo tabprobe 2>&1 | grep tabprobe            # asks running browsers whether their front window is private
"$APP" -EyezenDemo siteicons                                # the Sites list's rows with real site icons, light and dark
"$APP" -EyezenDemo activity -EyezenDemoStore /tmp/copy/Eyezen.store  # look at a COPY of a real store (sqlite3 ... ".backup"), never the live one
"$APP" -EyezenDemo medalrender -EyezenSnapshot /tmp/medals  # every award medal (light and dark), the showcase and a detail, as PNGs
"$APP" -EyezenDemo breakrender -EyezenSnapshot /tmp/breaks  # the break screen with each theme, and every exercise, as PNGs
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
  UI/           Menu bar, break screens (Break/Scenes) + exercise guides, dashboard, settings, onboarding
    Look/       The inks, type, buttons and dot pictures everything is drawn with
  Resources/    Newsreader (titles and big numbers) and the dot pictures
eyezenTests/    Swift Testing suites (engine, planner, insights, Claude Code parser, stats, preferences)
website/        Landing page (Next.js) — see website/README.md
Config/         Entitlements, icon generator, DMG background + dmgbuild settings, package.sh, make_cask.sh
```

The focus engine has no AppKit dependencies and takes an injectable clock, so the timer logic (long breaks, snoozes, natural breaks, idle rewind, post-call grace) is unit-tested directly.

## Look

The app and eyezen.dev share one look: seven flat inks, small corners, no shadows or gradients, and pictures made of round dots. `UI/Look/Paint.swift` has the colours, type, grounds and buttons; `UI/Look/Dots.swift` draws the pictures, clocks, bars and rings.

- A page is cream by day and ink by night. `.block(paint)` puts dark text on a flat colour and `.display()` puts light text on a dark card; both look the same in light and dark mode.
- Use `.soft` for supporting text and `.faint` for hints instead of `.secondary` and `.tertiary`. They follow the ink around them, and `LookTests` checks they stay readable on every ground.
- Titles and large numbers use `Text.title(size)`, which is Newsreader. Everything else is the system font.
- A dot usually means something: a minute, a break, a day. Bigger dots mean more time.
- The cats, the padlock and the far view come from `website/art`. After changing one there, run `node art/build.mjs` in `website/` and copy its JSON from `website/lib/dots/pictures/` to `eyezen/Resources/Pictures/`.

To regenerate the app icon: `swift Config/make_icon.swift eyezen/Assets.xcassets/AppIcon.appiconset`.

## Building the DMG

```bash
pip install dmgbuild==2.0.0
Config/package.sh 1.0.0          # → build/Eyezen.dmg
```

`package.sh` archives a Release build, signs it, and lays out the disk image with [dmgbuild](https://github.com/dmgbuild/dmgbuild) (no Finder scripting, so it runs headless). The window art comes from `Config/dmg/make_background.swift`. Set `DEVELOPER_ID` to sign for distribution, plus `NOTARY_PROFILE` (or `APPLE_ID`, `APPLE_TEAM_ID`, `APPLE_APP_PASSWORD`) to notarize; without them the build is ad-hoc signed. It writes to `build/`; set `BUILD_DIR` to use another folder.

## Releasing

To release: on the source repo's Releases page, click **Draft a new release**, create a tag named like `v1.0.0` (with the leading `v`), and click **Publish release**. Or run `gh release create v1.0.0 --generate-notes`. That runs `.github/workflows/release.yml`, which:

1. Checks the tag looks like `v1.2.3` and that `RELEASES_TOKEN` and `HOMEBREW_TAP_DEPLOY_KEY` really work, and stops with a clear error if not.
2. Builds `Eyezen.dmg` with `Config/package.sh` (version from the tag, build number from the run number).
3. Attaches it to the release in this repo.
4. Publishes it to the public [`christyjacob4/eyezen-releases`](https://github.com/christyjacob4/eyezen-releases), where `/releases/latest/download/Eyezen.dmg` is always the newest. `Config/install.sh` goes with it, and is how the website has people install Eyezen: `curl -fsSL https://eyezen.dev/install | sh` runs the copy in the newest release (`website/public/_redirects`).
5. Writes the cask with `Config/make_cask.sh` into [`christyjacob4/homebrew-eyezen`](https://github.com/christyjacob4/homebrew-eyezen) (and retires the old `librelook` cask), which is what `brew install --cask christyjacob4/eyezen/eyezen` installs.

Running the workflow by hand (Actions > Release > Run workflow) tries both keys, builds a DMG as a downloadable artifact and publishes nothing. It's the safe way to test.

Repository secrets (Settings > Secrets and variables > Actions on the source repo):

| Secret | What it is and where to get it |
|---|---|
| `RELEASES_TOKEN` | Required. A fine-grained personal access token (GitHub > Settings > Developer settings > Fine-grained tokens) limited to the `eyezen-releases` repo, with Repository permissions > Contents: Read and write. |
| `HOMEBREW_TAP_DEPLOY_KEY` | Required. The private half of an SSH key that can write to `homebrew-eyezen` and nothing else. Run `Config/make_tap_key.sh` once: it makes the key, adds it to the tap and saves this secret without showing it. |
| `DEVELOPER_ID_P12`, `DEVELOPER_ID_P12_PASSWORD` | Optional but needed for a smooth install. A Developer ID Application certificate (Apple Developer Program, $99 a year): create it at developer.apple.com > Certificates, install it, export it from Keychain Access as a `.p12` with a password, then `base64 -i cert.p12 \| pbcopy` for the secret. Without it builds are ad-hoc signed. |
| `APPLE_ID`, `APPLE_TEAM_ID`, `APPLE_APP_PASSWORD` | Optional, goes with the certificate. Your Apple ID email, the 10-character Team ID (developer.apple.com > Membership), and an app-specific password made at account.apple.com > Sign-In and Security. Together they notarize the build. |

Without the Apple secrets the first release still works, but macOS blocks the app on first open until the user clicks **Open Anyway** in System Settings > Privacy & Security. The install script avoids that because curl doesn't mark what it downloads, and the cask by removing the download mark (`com.apple.quarantine`) before it installs the app, and says so when it does. Once builds are notarized, it stops doing both by itself.

To check buying Pro in Dodo's test mode, buy it from the local site with a test card, then run `DodoTestModeTests` with the key (the file says how).

Release builds sell and check Eyezen Pro in Dodo's live mode, with the product ID in `eyezen/Licensing/LicenseManager.swift`. The website's buy buttons say "Available soon" until the `EYEZEN_CHECKOUT_URL` repository variable is set to the live payment link, `https://checkout.dodopayments.com/buy/pdt_0NvGPGMTVoKuipzct4s97?quantity=1`. Set it once Dodo has approved the account and eyezen.dev, then run the Website workflow again: until then that link refuses payments.

Pull requests run the app's tests, a DMG packaging smoke test, and the website's lint and build.
