# Eyezen

**Focus deeply. Rest your eyes.** · [eyezen.dev](https://eyezen.dev)

Eyezen is a menu bar app for macOS. It reminds you to look away from the screen, walks you through a short eye exercise, and shows where your time went. It's free, it keeps everything on your Mac, and it's built natively for macOS 26.

![A Focus Card from Eyezen with sample data: 5h 12m focused, 21 breaks, 95% eyes rested, a 60-day streak and the day's rhythm of apps and breaks](docs/focus-card.png)

## Features

- **Break reminders** on the rhythm you choose: Eye Care (20 minutes, then 30 seconds looking far away, and 5 minutes every hour), Pomodoro, Deep Work or Custom.
- **Guided eye exercises** sized to each break and based on [published research](docs/RESEARCH.md).
- **Smart pause** during calls, games and fullscreen apps, and while you're away. Any macOS Focus can pause Eyezen or switch its rhythm.
- **Time tracking** by app, website and Claude Code session, with a dashboard and CSV or JSON export.
- **Built into macOS**: a timer in the menu bar that turns lines into dots as a break gets closer, global shortcuts (⌃⌥⌘P, B, N, D) and Shortcuts actions.

## Install

Paste this in Terminal. It puts Eyezen in Applications and opens it, and the same line updates it later:

```bash
curl -fsSL https://eyezen.dev/install | sh
```

With Homebrew:

```bash
brew install --cask christyjacob4/eyezen/eyezen
```

Or download `Eyezen.dmg` from the [latest release](https://github.com/christyjacob4/eyezen-releases/releases/latest) and drag Eyezen into Applications. Requires macOS 26 Tahoe or later.

Eyezen isn't notarized by Apple yet. The two commands install it without the mark macOS puts on downloads, so it opens without Apple's check. If you download it yourself, macOS refuses to open it the first time: go to System Settings › Privacy & Security and click **Open Anyway**.

## Privacy

There's no account and no analytics. Eyezen goes online only to check a Pro license key and to fetch a site's icon from that site; your data stays in `~/Library/Application Support/Eyezen`. Every permission is optional: notifications for the awards you earn, Accessibility (called System & App Protection Override from macOS 27.3) for window titles and pausing media, and each browser asks once before Eyezen reads the site you're on. Call detection never turns on your camera or microphone.

## Development

See [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md) for building, tests, demo mode, packaging the DMG and releasing.

## License

Eyezen is source-available, not open source. You can read the code and use the official releases, but you can't copy, modify or redistribute it. See [LICENSE](LICENSE).
