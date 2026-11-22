# Eyezen

**Focus deeply. Rest your eyes.**

Eyezen is a free, open-source menu bar app for macOS. It reminds you to look away from your screen, guides you through a short eye exercise, and shows where your focus went — which apps, which sites, and which Claude Code sessions. Everything stays on your Mac.

Native SwiftUI · Swift 6 · designed for macOS 26 Liquid Glass · MIT licensed

---

## Features

**Breaks that fit how you work**
- Four rhythms: **Eye Care** (20 min focus / 20 s look-away, plus a 5-minute rest every hour), **Pomodoro** (25 / 5, long break every 4), **Deep Work** (50 / 10) and **Custom**.
- A heads-up notification before each break with **Start now** and **Snooze** actions.
- Snooze with a per-cycle limit, or turn on **strict mode** to hide Skip.
- The break screen covers every display.

**Guided eye exercises**
- Animated routines sized to the length of the break: *Look into the distance*, *Blink reset*, *Follow the dot*, *Near and far*, *Palming*. Long breaks add *Stand and stretch*, *Grab some water* and *Take a short walk*.
- Every exercise explains why it helps, honestly, with citations where they exist. Try any of them from the dashboard.

**Activity insights (time tracking)**
- Records the app in front, and for browsers (Chrome, Safari, Arc, Brave, Edge, Vivaldi, Dia) the site you're on.
- Window titles for editors and terminals, so you can see *which file* or *which project*.
- **Claude Code sessions**: which project, what the session was about (its AI title), branch, prompts and active time, read locally from `~/.claude/projects`.
- A dashboard with an hourly timeline by category, top apps, top sites, a searchable timeline, break history and streaks.
- Idle-aware, with per-app exclusions, a domains-only mode (the default), retention limits, and CSV/JSON export.

**Smart pause**
- Pauses during calls (camera or microphone in use — no camera or mic permission needed), while you play a game (any app listed as a game, windowed or fullscreen), when you're idle, when the screen locks or sleeps, in fullscreen apps, in focus apps you choose, and outside your working hours.
- **Focus filters**: in System Settings › Focus › Add Filter › Eyezen, each macOS Focus can pause breaks or switch the rhythm (say, Deep Work while your Work Focus is on). Eyezen goes back to normal when the Focus ends.
- Step away for longer than a break and Eyezen counts it as one and starts fresh.
- After a call, you get at least a minute before a break.

**Fits into macOS**
- Menu bar progress ring with an optional countdown, and a Liquid Glass popover with controls and today's stats.
- Global shortcuts: <kbd>⌃⌥⌘P</kbd> pause/resume · <kbd>⌃⌥⌘B</kbd> break now · <kbd>⌃⌥⌘N</kbd> snooze · <kbd>⌃⌥⌘D</kbd> dashboard.
- Shortcuts app actions: Start Focus, Pause, Resume, Take a Break, Skip Break, Get Focus Status.
- Optional: pause music and video during breaks.

## Install

```bash
brew install --cask christyjacob4/eyezen/eyezen
```

Or download `Eyezen.dmg` from the [latest release](https://github.com/christyjacob4/eyezen/releases/latest) and drag Eyezen into Applications. If you open it straight from the disk image or Downloads, Eyezen offers to move itself into Applications, then walks you through a one-minute setup.

> Builds aren't notarized yet, so the first time you open Eyezen macOS will refuse. Open System Settings › Privacy & Security, scroll down and click **Open Anyway** next to Eyezen. You only need to do this once. (On macOS 15 and later, right-click › Open no longer works for this.)

**Requires macOS 26 Tahoe or later.**

## Permissions

All optional. Eyezen works without any of them; each unlocks a little more.

| Permission | What it's for |
|---|---|
| Notifications | The heads-up before each break |
| Accessibility | Window titles for activity insights; pausing media during breaks |
| Automation (per browser) | Reading the active tab's address and title. Each browser asks once. |

Call detection uses CoreMediaIO and CoreAudio device state, so it never needs camera or microphone access and never turns them on.

## Privacy

No accounts, no analytics, no network requests. Statistics and activity live in a local SwiftData store at `~/Library/Application Support/Eyezen/`. By default only the domain of a page is stored, never the full URL. You can exclude apps, export everything, or delete your activity history at any time.

## The research

The evidence for screen breaks is real but modest, and Eyezen is a habit tool, not a medical device. If your eyes hurt or your vision changes, see an optometrist.

- Talens-Estarelles et al., *Contact Lens & Anterior Eye* (2023) — two weeks of 20-20-20 reminders reduced digital eye strain and dry-eye symptoms. [PubMed](https://pubmed.ncbi.nlm.nih.gov/35963776/)
- Johnson & Rosenfield, *Optometry and Vision Science* (2023) — 20-second breaks alone didn't reduce symptoms; the authors suggest longer breaks. This is why Eye Care adds an hourly 5-minute rest.
- Kim et al., *Contact Lens & Anterior Eye* (2021) — blinking exercises improved tear-film stability and reduced incomplete blinks. [doi:10.1016/j.clae.2020.04.014](https://doi.org/10.1016/j.clae.2020.04.014)
- Wolffsohn et al., *Contact Lens & Anterior Eye* (2025) — 15 close-squeeze-open blinks, 3× a day, worked best. [doi:10.1016/j.clae.2025.102453](https://doi.org/10.1016/j.clae.2025.102453)
- Albulescu et al., *PLOS ONE* (2022) — meta-analysis: micro-breaks boost vigor and reduce fatigue; longer breaks help performance more. [doi:10.1371/journal.pone.0272460](https://doi.org/10.1371/journal.pone.0272460)

---

## Development

Requirements: Xcode 26 or later (Swift 6.2+), macOS 26.

```bash
open eyezen.xcodeproj          # then ⌘R

# or from the command line
xcodebuild -project eyezen.xcodeproj -scheme eyezen -destination 'platform=macOS' build
xcodebuild -project eyezen.xcodeproj -scheme eyezen -destination 'platform=macOS' test
```

The project uses Swift 6 language mode with complete concurrency checking, `MainActor` default isolation and Approachable Concurrency. State is `@Observable`; there is no Combine.

### Demo mode (Debug builds)

Launch with `-EyezenDemo <screen>` to open a screen with sample data. It uses an in-memory store, a throwaway defaults suite and fake Claude Code transcripts, so your real data is never touched.

```bash
APP=path/to/Debug/eyezen.app/Contents/MacOS/eyezen
"$APP" -EyezenDemo dashboard            # also: activity, breaks, exercises, panel, break, longbreak, settings, onboarding, move
"$APP" -EyezenDemo panel -EyezenAppearance dark
"$APP" -EyezenDemo onboarding -EyezenOnboardingStep 3      # open onboarding at a step (0–6)
"$APP" -EyezenDemo install -EyezenDMGBackground "$PWD/Config/dmg/background.tiff"   # preview of the DMG window
```

To try *Move to Applications* without touching `/Applications`, run the app from any disk image with `-EyezenApplicationsDir /tmp/apps`.

### Layout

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

### Building the DMG

```bash
pip install dmgbuild==2.0.0
Config/package.sh 2.0.0          # → build/Eyezen.dmg
```

`package.sh` archives a Release build, signs it, and lays out the disk image with [dmgbuild](https://github.com/dmgbuild/dmgbuild) (no Finder scripting, so it runs headless). The window art comes from `Config/dmg/make_background.swift`. Set `DEVELOPER_ID` to sign for distribution, plus `NOTARY_PROFILE` (or `APPLE_ID`, `APPLE_TEAM_ID`, `APPLE_APP_PASSWORD`) to notarize; without them the build is ad-hoc signed.

### Releasing

Publishing a GitHub release tagged `vX.Y.Z` runs `.github/workflows/release.yml`. It builds `Eyezen.dmg` with `package.sh`, attaches it to the release, and writes the cask (`Config/make_cask.sh`) to [`christyjacob4/homebrew-eyezen`](https://github.com/christyjacob4/homebrew-eyezen). Running the workflow by hand builds a DMG as an artifact without publishing anything.

Repository secrets:

| Secret | Needed for |
|---|---|
| `HOMEBREW_TAP_TOKEN` | Pushing the cask to the tap (a token with write access to `homebrew-eyezen`). Without it the cask step is skipped with a warning. |
| `DEVELOPER_ID_P12`, `DEVELOPER_ID_P12_PASSWORD` | Optional. A base64 Developer ID Application certificate; without it builds are ad-hoc signed. |
| `APPLE_ID`, `APPLE_TEAM_ID`, `APPLE_APP_PASSWORD` | Optional. Notarization. Once builds are notarized, the cask drops its Gatekeeper caveat. |

Pull requests run the app's tests, a DMG packaging smoke test, and the website's lint and build.

## License

[MIT](LICENSE)
