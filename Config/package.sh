#!/usr/bin/env bash
# Builds a release Eyezen.app and packages it as build/Eyezen.dmg.
#
#   Config/package.sh 1.0.0 [build-number]
#
# Output goes to build/ (gitignored); set BUILD_DIR to put it somewhere else.
#
# Signing: with DEVELOPER_ID set (e.g. "Developer ID Application: Name (TEAMID)")
# the app and DMG are signed for distribution; otherwise they are ad-hoc signed.
# Notarization runs when NOTARY_PROFILE (a `notarytool store-credentials` profile)
# or APPLE_ID + APPLE_TEAM_ID + APPLE_APP_PASSWORD are set.
set -euo pipefail

VERSION="${1:?usage: Config/package.sh <version> [build-number]}"
BUILD_NUMBER="${2:-1}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD="${BUILD_DIR:-$ROOT/build}"
STAGE="$BUILD/dmg"
APP="$STAGE/Eyezen.app"
DMG="$BUILD/Eyezen.dmg"
IDENTITY="${DEVELOPER_ID:--}"

cd "$ROOT"
rm -rf "$BUILD/eyezen.xcarchive" "$STAGE" "$DMG"
mkdir -p "$STAGE"

echo "==> Archiving Eyezen $VERSION ($BUILD_NUMBER)"
xcodebuild archive \
  -project eyezen.xcodeproj \
  -scheme eyezen \
  -configuration Release \
  -archivePath "$BUILD/eyezen.xcarchive" \
  -destination 'generic/platform=macOS' \
  -quiet \
  MARKETING_VERSION="$VERSION" \
  CURRENT_PROJECT_VERSION="$BUILD_NUMBER" \
  CODE_SIGN_IDENTITY=- \
  CODE_SIGN_STYLE=Manual \
  DEVELOPMENT_TEAM=

echo "==> Staging Eyezen.app"
ditto "$BUILD/eyezen.xcarchive/Products/Applications/eyezen.app" "$APP"

echo "==> Signing with ${IDENTITY/#-/an ad-hoc signature}"
SIGN_FLAGS=(--force --options runtime --entitlements Config/Eyezen.entitlements --sign "$IDENTITY")
[[ "$IDENTITY" != "-" ]] && SIGN_FLAGS+=(--timestamp)
codesign "${SIGN_FLAGS[@]}" "$APP"
codesign --verify --strict --verbose=2 "$APP"

echo "==> Volume icon"
ICONSET="$BUILD/Eyezen.iconset"
rm -rf "$ICONSET" && mkdir -p "$ICONSET"
cp eyezen/Assets.xcassets/AppIcon.appiconset/icon_*.png "$ICONSET/"
iconutil -c icns "$ICONSET" -o "$BUILD/Eyezen.icns"

echo "==> Building the disk image"
DMGBUILD="${DMGBUILD:-dmgbuild}"
"$DMGBUILD" -s Config/dmg/settings.py -D app="$APP" -D icon="$BUILD/Eyezen.icns" "Eyezen" "$DMG"

if [[ "$IDENTITY" != "-" ]]; then
  codesign --force --timestamp --sign "$IDENTITY" "$DMG"
fi

NOTARIZED=false
if [[ "$IDENTITY" != "-" ]]; then
  if [[ -n "${NOTARY_PROFILE:-}" ]]; then
    AUTH=(--keychain-profile "$NOTARY_PROFILE")
  elif [[ -n "${APPLE_ID:-}" && -n "${APPLE_TEAM_ID:-}" && -n "${APPLE_APP_PASSWORD:-}" ]]; then
    AUTH=(--apple-id "$APPLE_ID" --team-id "$APPLE_TEAM_ID" --password "$APPLE_APP_PASSWORD")
  fi
  if [[ -n "${AUTH+x}" ]]; then
    echo "==> Notarizing"
    xcrun notarytool submit "$DMG" "${AUTH[@]}" --wait
    xcrun stapler staple "$DMG"
    NOTARIZED=true
  fi
fi

echo "$NOTARIZED" > "$BUILD/notarized"
shasum -a 256 "$DMG" | awk '{print $1}' > "$BUILD/Eyezen.dmg.sha256"
echo "==> $DMG ($(du -h "$DMG" | cut -f1), sha256 $(cat "$BUILD/Eyezen.dmg.sha256"), notarized: $NOTARIZED)"
