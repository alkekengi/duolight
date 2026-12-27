#!/bin/bash
# Packs DuoLight.app, made by ./make-app.sh, in dist/DuoLight.dmg: open it and drag DuoLight onto Applications.
# Installer/ holds the look of its window.
set -euo pipefail
cd "$(dirname "$0")"
[ -d DuoLight.app ] || { echo "Run ./make-app.sh first."; exit 1; }
WORK="$(mktemp -d)"
STAGE="$WORK/stage"; MOUNT="$WORK/mount"
trap 'hdiutil detach -quiet "$MOUNT" 2>/dev/null || true; rm -rf "$WORK"' EXIT
mkdir -p "$STAGE/.background" "$MOUNT" dist
ditto DuoLight.app "$STAGE/DuoLight.app"
ln -s /Applications "$STAGE/Applications"
cp Installer/background.tiff "$STAGE/.background/"
[ ! -f Installer/DS_Store ] || cp Installer/DS_Store "$STAGE/.DS_Store"
cp Assets/DuoLight.icns "$STAGE/.VolumeIcon.icns"
hdiutil create -quiet -format UDRW -fs HFS+ -volname DuoLight -srcfolder "$STAGE" "$WORK/draft.dmg"
# The disk shows the app icon only if this flag is set on the disk itself.
hdiutil attach -quiet -nobrowse -noautoopen -mountpoint "$MOUNT" "$WORK/draft.dmg"
SetFile -a C "$MOUNT"
hdiutil detach -quiet "$MOUNT"
hdiutil convert -quiet -ov -format ULFO "$WORK/draft.dmg" -o dist/DuoLight.dmg
echo "OK -> dist/DuoLight.dmg"
