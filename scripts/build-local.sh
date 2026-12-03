#!/bin/zsh
# Bygger Gångertabellen.app utan Xcode, med bara Command Line Tools (xcode-select --install),
# och installerar den i ~/Applications.
#
# Användning:
#   ./scripts/build-local.sh          bygger och installerar
#   ./scripts/build-local.sh --open   bygger, installerar och startar
#   ./scripts/build-local.sh --output <mapp>
#                                     bygger och lägger appen i <mapp> utan att installera
#                                     (används av scripts/build-release.sh)
#
# Miljövariabler: APP_VERSION (t.ex. 1.2.0) och APP_BUILD (t.ex. 42).
#
# I macOS 26-SDK:n är SwiftUI:s @State ett makro vars plugin bara följer med Xcode.
# Skriptet bygger därför från en tillfällig kopia där @State byts mot LocalState
# (scripts/LocalStateShim.swift). Källkoden i projektet ändras inte.
#
# Bygget sker i en temporär mapp, eftersom mappar som synkas med iCloud (t.ex. Skrivbordet)
# lägger på metadata som codesign inte accepterar.
set -euo pipefail

ROOT="${0:A:h:h}"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
APP="$WORK/Gangertabell.app"
DEST="$HOME/Applications/Gangertabell.app"
ARCH="$(uname -m)"
VERSION="${APP_VERSION:-1.0}"
BUILD="${APP_BUILD:-1}"
OUTPUT=""
OPEN=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --open) OPEN=1 ;;
    --output) OUTPUT="$2"; shift ;;
    *) echo "Okänt argument: $1" >&2; exit 1 ;;
  esac
  shift
done

echo "Kompilerar …"
mkdir -p "$WORK/src" "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp -R "$ROOT/Gangertabell" "$WORK/src/"
find "$WORK/src" -name '*.swift' -exec sed -i '' 's/@State /@LocalState /g' {} +
cp "$ROOT/scripts/LocalStateShim.swift" "$WORK/src/Gangertabell/"

swiftc -O -swift-version 5 -parse-as-library \
  -target "$ARCH-apple-macos14.0" \
  -module-name Gangertabell \
  $(find "$WORK/src/Gangertabell" -name '*.swift') \
  -o "$APP/Contents/MacOS/Gangertabell"

cp "$ROOT"/Gangertabell/Resources/*.json "$APP/Contents/Resources/"

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleExecutable</key><string>Gangertabell</string>
  <key>CFBundleIdentifier</key><string>se.studentplugg.gangertabell</string>
  <key>CFBundleName</key><string>Gångertabellen</string>
  <key>CFBundleDisplayName</key><string>Gångertabellen</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>CFBundleVersion</key><string>$BUILD</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>LSApplicationCategoryType</key><string>public.app-category.education</string>
  <key>NSHighResolutionCapable</key><true/>
  <key>NSPhotoLibraryAddUsageDescription</key><string>Gångertabellen sparar bara bilder du själv väljer att dela. Appen läser aldrig ditt bildbibliotek.</string>
</dict>
</plist>
PLIST

xattr -cr "$APP"
codesign --force --sign - --entitlements "$ROOT/Config/Gangertabell.entitlements" "$APP"

if [[ -n "$OUTPUT" ]]; then
  mkdir -p "$OUTPUT"
  rm -rf "$OUTPUT/Gangertabell.app"
  ditto "$APP" "$OUTPUT/Gangertabell.app"
  echo "Byggd: $OUTPUT/Gangertabell.app"
  exit 0
fi

mkdir -p "$HOME/Applications"
pkill -f "$DEST/Contents/MacOS/Gangertabell" 2>/dev/null || true
rm -rf "$DEST"
ditto "$APP" "$DEST"
echo "Installerad: $DEST"

if [[ $OPEN == 1 ]]; then open "$DEST"; fi
