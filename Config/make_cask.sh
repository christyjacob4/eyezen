#!/usr/bin/env bash
# Prints the Homebrew cask for a release.
#
#   Config/make_cask.sh <version> <sha256> [url] [notarized]
set -euo pipefail

VERSION="${1:?usage: Config/make_cask.sh <version> <sha256> [url] [notarized]}"
SHA256="${2:?missing sha256}"
# Single quotes: #{version} is Ruby interpolation for Homebrew, not bash.
DEFAULT_URL='https://github.com/christyjacob4/eyezen-releases/releases/download/v#{version}/Eyezen.dmg'
URL="${3:-$DEFAULT_URL}"
NOTARIZED="${4:-false}"

cat <<CASK
cask "eyezen" do
  version "${VERSION}"
  sha256 "${SHA256}"

  url "${URL}"
  name "Eyezen"
  desc "Menu bar break reminders with guided eye exercises and activity insights"
  homepage "https://eyezen.dev/"

  livecheck do
    url :url
    strategy :github_latest
  end

  depends_on macos: :tahoe

  app "Eyezen.app"
CASK

# macOS refuses to open a download Apple hasn't notarized. Without the mark that says it was downloaded, it opens.
# This runs before the app is moved to Applications, where Homebrew may not be allowed to change it.
if [[ "$NOTARIZED" != "true" ]]; then
  cat <<'CASK'

  preflight_steps do
    run "/usr/bin/xattr", args: ["-dr", "com.apple.quarantine", "{{staged_path}}/Eyezen.app"]
  end
CASK
fi

cat <<'CASK'

  uninstall quit: "orionlabs.work.eyezen"

  zap trash: [
    "~/Library/Application Support/Eyezen",
    "~/Library/Caches/orionlabs.work.eyezen",
    "~/Library/HTTPStorages/orionlabs.work.eyezen",
    "~/Library/Preferences/orionlabs.work.eyezen.plist",
    "~/Library/Saved Application State/orionlabs.work.eyezen.savedState",
  ]
CASK

if [[ "$NOTARIZED" != "true" ]]; then
  cat <<'CASK'

  caveats <<~EOS
    Eyezen isn't notarized by Apple yet, so macOS would refuse to open it. This cask
    removes the mark macOS puts on downloads, so Eyezen opens without Apple's check.
  EOS
CASK
fi

echo "end"
