#!/usr/bin/env bash
# Makes the key the release workflow uses to update the Homebrew cask. Run it once:
#
#   Config/make_tap_key.sh
#
# The public half becomes a deploy key on the tap, which can write to that repo and nothing else.
# The private half goes straight into this repo's HOMEBREW_TAP_DEPLOY_KEY secret. It's never shown,
# and no copy is kept. Needs `gh`, signed in as the owner of both repos.
set -euo pipefail

SOURCE_REPO="christyjacob4/eyezen"
TAP_REPO="christyjacob4/homebrew-eyezen"

folder="$(mktemp -d)"
trap 'rm -rf "$folder"' EXIT
chmod 700 "$folder"

ssh-keygen -q -t ed25519 -N "" -C "eyezen releases" -f "$folder/key"
gh repo deploy-key add "$folder/key.pub" --repo "$TAP_REPO" --title "Eyezen releases" --allow-write
gh secret set HOMEBREW_TAP_DEPLOY_KEY --repo "$SOURCE_REPO" < "$folder/key"

echo "Done. The release workflow can now update $TAP_REPO."
