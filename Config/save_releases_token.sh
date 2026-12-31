#!/usr/bin/env bash
# Saves the token the release workflow publishes with. Run it, then copy the token on GitHub:
#
#   Config/save_releases_token.sh
#
# It waits for a GitHub token on the clipboard, checks that it can publish, puts it in this repo's
# RELEASES_TOKEN secret and clears the clipboard. The token is never shown. It expires after a
# year, so this is also how to renew it. docs/DEVELOPMENT.md says how to make one.
set -euo pipefail

SOURCE_REPO="christyjacob4/eyezen"
PUBLIC_REPO="christyjacob4/eyezen-releases"

echo "Copy the token on GitHub now. Waiting for it for up to 5 minutes…"
token=""
for _ in $(seq 300); do
  token="$(pbpaste | tr -d '[:space:]')"
  [[ "$token" =~ ^github_pat_[A-Za-z0-9_]{50,}$ ]] && break
  token=""
  sleep 1
done
if [[ -z "$token" ]]; then
  echo "No token was copied. Run this again when you're ready." >&2
  exit 1
fi

# Drafting release notes needs the same permission as publishing a release, and saves nothing.
if ! GH_TOKEN="$token" gh api -X POST "repos/$PUBLIC_REPO/releases/generate-notes" -f tag_name=v0.0.0 > /dev/null; then
  echo "That token can't publish to $PUBLIC_REPO, so it wasn't saved. It needs that repository, with Contents: Read and write." >&2
  exit 1
fi

printf '%s' "$token" | gh secret set RELEASES_TOKEN --repo "$SOURCE_REPO"
pbcopy < /dev/null
echo "Done. The token works and is saved, and your clipboard is clear."
