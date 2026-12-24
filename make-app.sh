#!/bin/bash
# Builds DuoLight.app next to this script.
set -euo pipefail
cd "$(dirname "$0")"
# macOS caches Control Center buttons by build number: it must change every time.
BUILD="$(date +%Y%m%d%H%M%S)"
# The same number as the release tag on GitHub, without the "v".
VERSION="${VERSION:-0.1.0}"
swift build -c release --product DuoLight
BIN="$(swift build -c release --show-bin-path)/DuoLight"
rm -rf DuoLight.app
mkdir -p DuoLight.app/Contents/MacOS DuoLight.app/Contents/Resources
cp Assets/DuoLight.icns DuoLight.app/Contents/Resources/
cp -R Resources/*.lproj DuoLight.app/Contents/Resources/
cp "$BIN" DuoLight.app/Contents/MacOS/DuoLight
cat > DuoLight.app/Contents/Info.plist <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleIdentifier</key><string>local.duolight.app</string>
  <key>CFBundleDevelopmentRegion</key><string>en</string>
  <key>CFBundleName</key><string>DuoLight</string>
  <key>CFBundleExecutable</key><string>DuoLight</string>
  <key>CFBundleIconFile</key><string>DuoLight</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>0.1.0</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>LSApplicationCategoryType</key><string>public.app-category.utilities</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>LSUIElement</key><true/>
</dict>
</plist>
PLIST
plutil -replace CFBundleShortVersionString -string "$VERSION" DuoLight.app/Contents/Info.plist
plutil -replace CFBundleVersion -string "$BUILD" DuoLight.app/Contents/Info.plist

# Control Center buttons: need Xcode to build and macOS 26 to run.
XCODE="${XCODE:-/Applications/Xcode.app}"
if [ -d "$XCODE" ]; then
  DEVELOPER_DIR="$XCODE/Contents/Developer" xcodebuild -quiet -project Controls/Controls.xcodeproj \
    -target DuoLightControls -configuration Release ARCHS="$(uname -m)" CURRENT_PROJECT_VERSION="$BUILD" MARKETING_VERSION="$VERSION" \
    SYMROOT="$PWD/.build/controls" OBJROOT="$PWD/.build/controls/obj"
  mkdir -p DuoLight.app/Contents/PlugIns
  cp -R .build/controls/Release/DuoLightControls.appex DuoLight.app/Contents/PlugIns/
  # Same translations for the buttons.
  cp -R Resources/*.lproj DuoLight.app/Contents/PlugIns/DuoLightControls.appex/Contents/Resources/
  codesign --force --sign "${SIGN_ID:--}" --entitlements Controls/Controls.entitlements DuoLight.app/Contents/PlugIns/DuoLightControls.appex
else
  echo "Xcode not found: building without the Control Center buttons."
fi
codesign --force --sign "${SIGN_ID:--}" DuoLight.app
codesign --verify --strict --deep DuoLight.app
echo "OK -> $PWD/DuoLight.app"
