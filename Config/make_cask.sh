#!/usr/bin/env bash
# Prints the Homebrew cask for a release.
#
#   Config/make_cask.sh <version> <sha256> [url] [notarized]
set -euo pipefail

VERSION="${1:?usage: Config/make_cask.sh <version> <sha256> [url] [notarized]}"
SHA256="${2:?missing sha256}"
# Single quotes: #{version} is Ruby interpolation for Homebrew, not bash.
DEFAULT_URL='https://github.com/christyjacob4/eyezen/releases/download/v#{version}/Eyezen.dmg'
URL="${3:-$DEFAULT_URL}"
NOTARIZED="${4:-false}"

cat <<CASK
cask "eyezen" do
  version "${VERSION}"
  sha256 "${SHA256}"

  url "${URL}"
  name "Eyezen"
  desc "Menu bar break reminders with guided eye exercises and activity insights"
  homepage "https://github.com/christyjacob4/eyezen"

  livecheck do
    url :url
    strategy :github_latest
  end

  depends_on macos: :tahoe

  app "Eyezen.app"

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
    This build of Eyezen isn't notarized by Apple yet. The first time you open it,
    macOS will refuse; open System Settings › Privacy & Security and click
    "Open Anyway" next to Eyezen. You only need to do this once.
  EOS
CASK
fi

echo "end"
