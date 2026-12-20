#!/bin/bash
# Redraws Assets/DuoLight.icns and the Control Center symbol. Only needed after changing the lamp or the colours.
set -euo pipefail
cd "$(dirname "$0")"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
mkdir "$WORK/DuoLight.iconset"
cp Tools/make-icon.swift "$WORK/main.swift"
swiftc Sources/DuoLightCore/Lamp.swift "$WORK/main.swift" -o "$WORK/make-icon"
"$WORK/make-icon" "$WORK/DuoLight.iconset" Controls/Sources/Assets.xcassets/duolight.symbolset/duolight.svg
iconutil -c icns "$WORK/DuoLight.iconset" -o Assets/DuoLight.icns
echo "OK -> Assets/DuoLight.icns"
