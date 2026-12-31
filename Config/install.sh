#!/bin/sh
# Installs the newest Eyezen, or updates the one that's there:
#
#   curl -fsSL https://eyezen.dev/install | sh
#
# Browsers mark what they download, and macOS refuses to open a marked app that Apple hasn't notarized. curl adds no
# mark, so Eyezen just opens. The release workflow attaches this file to every release, and eyezen.dev/install points
# at the newest one.
set -eu

DMG=https://github.com/christyjacob4/eyezen-releases/releases/latest/download/Eyezen.dmg
FOLDER=/Applications
ID=orionlabs.work.eyezen

fail() {
  printf '\n%s\n' "$1" >&2
  exit 1
}

# Asks Eyezen to quit, the way its own Quit button does, and prints how many copies are still running.
quit() {
  osascript -l JavaScript - "$ID" <<'JS'
ObjC.import("AppKit");
function run([id]) {
  const running = () => $.NSRunningApplication.runningApplicationsWithBundleIdentifier(id).js;
  running().forEach((app) => app.terminate);
  for (let i = 0; i < 50 && running().length; i++) $.NSRunLoop.currentRunLoop.runUntilDate($.NSDate.dateWithTimeIntervalSinceNow(0.1));
  return running().length;
}
JS
}

work=
new=
app=
clean() {
  [ -z "$work" ] && return
  # Stopped between taking the old copy away and putting the new one in: the old one goes back.
  if [ -e "$work/old.app" ] && [ ! -e "$app" ]; then mv "$work/old.app" "$app"; fi
  hdiutil detach "$work/disk" -force >/dev/null 2>&1 || true
  rm -rf "$work"
  [ -z "$new" ] || rm -rf "$new"
}

# Everything is in here, so nothing runs if the download of this file is cut short.
main() {
  [ "$(uname -s)" = Darwin ] || fail "Eyezen is only for macOS right now. Windows and Linux are coming soon."
  [ "$(sw_vers -productVersion | cut -d. -f1)" -ge 26 ] || fail "Eyezen needs macOS 26 Tahoe or later."

  trap clean EXIT
  trap 'exit 1' HUP INT TERM
  work=$(mktemp -d)

  echo "Downloading Eyezen"
  curl -fL --progress-bar "$DMG" -o "$work/Eyezen.dmg" || fail "The download didn't finish. Check your connection and try again."
  hdiutil attach "$work/Eyezen.dmg" -nobrowse -readonly -mountpoint "$work/disk" </dev/null >/dev/null 2>&1 ||
    fail "The download is damaged. Try again."

  [ -w "$FOLDER" ] || FOLDER=$HOME/Applications
  mkdir -p "$FOLDER"
  app=$FOLDER/Eyezen.app
  new=$FOLDER/.Eyezen-new.app
  rm -rf "$new"
  ditto "$work/disk/Eyezen.app" "$new" || fail "Eyezen couldn't be copied to $FOLDER."
  codesign --verify --deep --strict "$new" 2>/dev/null || fail "The download is damaged. Try again."
  # Some terminal apps mark what's downloaded in them.
  xattr -dr com.apple.quarantine "$new" 2>/dev/null || true

  [ "$(quit)" = 0 ] || fail "Eyezen is still open. Quit it, then run this again."
  if [ -e "$app" ]; then
    mv "$app" "$work/old.app" 2>/dev/null ||
      fail "macOS didn't let your terminal replace Eyezen. Allow it in System Settings > Privacy & Security > App Management, or move Eyezen to the Trash, then run this again."
  fi
  mv "$new" "$app" || fail "Eyezen couldn't be moved to $FOLDER."

  version=$(defaults read "$app/Contents/Info" CFBundleShortVersionString)
  open "$app" || fail "Eyezen $version is in $FOLDER, but it didn't open. Try opening it from there."
  echo "Eyezen $version is installed and open. You'll find it in the menu bar."
}

main
