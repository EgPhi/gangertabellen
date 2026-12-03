#!/bin/zsh
# Bygger en release av Gångertabellen och paketerar den som .zip och .dmg i dist/.
#
# Användning:
#   ./scripts/build-release.sh               version tas från APP_VERSION eller git-taggen
#   APP_VERSION=1.2.0 ./scripts/build-release.sh
#
# Med Xcode installerat byggs Release-konfigurationen med xcodebuild. Finns bara
# Command Line Tools används scripts/build-local.sh i stället.
#
# Signering och notarisering är frivilliga. De körs bara om miljövariablerna finns:
#   DEVELOPER_ID_APPLICATION   t.ex. "Developer ID Application: Namn Efternamn (TEAMID1234)"
#   NOTARY_APPLE_ID            Apple-ID för notarisering
#   NOTARY_TEAM_ID             Team-ID (10 tecken)
#   NOTARY_PASSWORD            app-specifikt lösenord (appleid.apple.com)
#   NOTARY_KEYCHAIN_PROFILE    alternativ: namn på en profil sparad med
#                              `xcrun notarytool store-credentials`
# Saknas de blir appen ad hoc-signerad. Den går då att köra, men Gatekeeper
# frågar första gången (se README).
set -euo pipefail

ROOT="${0:A:h:h}"
DIST="$ROOT/dist"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
ENTITLEMENTS="$ROOT/Config/Gangertabell.entitlements"
APP_NAME="Gångertabellen"

VERSION="${APP_VERSION:-}"
if [[ -z "$VERSION" ]]; then
  VERSION="$(git -C "$ROOT" describe --tags --abbrev=0 2>/dev/null || echo 1.0.0)"
fi
VERSION="${VERSION#v}"
BUILD="${APP_BUILD:-$(git -C "$ROOT" rev-list --count HEAD 2>/dev/null || echo 1)}"
echo "Version $VERSION ($BUILD)"

# 1. Bygg ----------------------------------------------------------------------
APP="$WORK/Gangertabell.app"
if xcodebuild -version >/dev/null 2>&1; then
  echo "Bygger med xcodebuild …"
  xcodebuild -project "$ROOT/Gangertabell.xcodeproj" -scheme Gangertabell \
    -configuration Release -derivedDataPath "$WORK/dd" \
    MARKETING_VERSION="$VERSION" CURRENT_PROJECT_VERSION="$BUILD" \
    CODE_SIGN_IDENTITY="-" build | tail -n 5
  ditto "$WORK/dd/Build/Products/Release/Gangertabell.app" "$APP"
else
  echo "xcodebuild saknas, bygger med Command Line Tools …"
  APP_VERSION="$VERSION" APP_BUILD="$BUILD" "$ROOT/scripts/build-local.sh" --output "$WORK"
fi
xattr -cr "$APP"

# 2. Signera (frivilligt) --------------------------------------------------------
SIGNED=0
if [[ -n "${DEVELOPER_ID_APPLICATION:-}" ]]; then
  echo "Signerar med $DEVELOPER_ID_APPLICATION …"
  codesign --force --deep --options runtime --timestamp \
    --entitlements "$ENTITLEMENTS" \
    --sign "$DEVELOPER_ID_APPLICATION" "$APP"
  codesign --verify --strict --verbose=2 "$APP"
  SIGNED=1
else
  echo "DEVELOPER_ID_APPLICATION saknas: hoppar över Developer ID-signering (ad hoc-signerad)."
  codesign --force --sign - --entitlements "$ENTITLEMENTS" "$APP"
fi

notarize() {
  local file="$1"
  if [[ -n "${NOTARY_KEYCHAIN_PROFILE:-}" ]]; then
    xcrun notarytool submit "$file" --keychain-profile "$NOTARY_KEYCHAIN_PROFILE" --wait
  else
    xcrun notarytool submit "$file" --apple-id "$NOTARY_APPLE_ID" \
      --team-id "$NOTARY_TEAM_ID" --password "$NOTARY_PASSWORD" --wait
  fi
}

CAN_NOTARIZE=0
if [[ $SIGNED == 1 ]] && { [[ -n "${NOTARY_KEYCHAIN_PROFILE:-}" ]] || \
   [[ -n "${NOTARY_APPLE_ID:-}" && -n "${NOTARY_TEAM_ID:-}" && -n "${NOTARY_PASSWORD:-}" ]]; }; then
  CAN_NOTARIZE=1
else
  echo "Notariseringsuppgifter saknas: hoppar över notarisering."
fi

# 3. Notarisera appen och häfta biljetten --------------------------------------------
if [[ $CAN_NOTARIZE == 1 ]]; then
  echo "Notariserar appen …"
  ditto -c -k --keepParent "$APP" "$WORK/notarize.zip"
  notarize "$WORK/notarize.zip"
  xcrun stapler staple "$APP"
fi

# 4. Paketera ------------------------------------------------------------------
mkdir -p "$DIST"
BASE="Gangertabellen-$VERSION"
ZIP="$DIST/$BASE.zip"
DMG="$DIST/$BASE.dmg"
rm -f "$ZIP" "$DMG"

ditto -c -k --keepParent "$APP" "$ZIP"
echo "Skrev $ZIP"

STAGE="$WORK/dmg"
mkdir -p "$STAGE"
ditto "$APP" "$STAGE/Gangertabell.app"
ln -s /Applications "$STAGE/Applications"
hdiutil create -volname "$APP_NAME $VERSION" -srcfolder "$STAGE" \
  -fs HFS+ -format UDZO -ov "$DMG" >/dev/null
if [[ $SIGNED == 1 ]]; then
  codesign --force --timestamp --sign "$DEVELOPER_ID_APPLICATION" "$DMG"
fi
if [[ $CAN_NOTARIZE == 1 ]]; then
  echo "Notariserar skivavbilden …"
  notarize "$DMG"
  xcrun stapler staple "$DMG"
fi
echo "Skrev $DMG"

( cd "$DIST" && shasum -a 256 "$BASE.zip" "$BASE.dmg" > "$BASE.sha256" )
echo "Klart. Filer i $DIST:"
ls -lh "$DIST"
