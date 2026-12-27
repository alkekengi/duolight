#!/bin/bash
# Packs DuoLight for a GitHub release and updates the Homebrew cask to match, if alkekengi/homebrew-tap is next to this folder.
# TAP=<folder> says that it is somewhere else.
# Usage: ./make-release.sh 0.2.0
set -euo pipefail
cd "$(dirname "$0")"
export VERSION="${1:?Usage: ./make-release.sh 0.2.0}"
./make-app.sh
[ -d DuoLight.app/Contents/PlugIns/DuoLightControls.appex ] || { echo "A release needs the Control Center buttons: install Xcode."; exit 1; }
mkdir -p dist
ZIP="dist/DuoLight-$VERSION.zip"
rm -f "$ZIP"
ditto -c -k --keepParent DuoLight.app "$ZIP"
cp "$ZIP" dist/DuoLight.zip   # the same file, with a name that never changes, for links
./make-dmg.sh
SHA="$(shasum -a 256 "$ZIP" | cut -d' ' -f1)"
CASK="${TAP:-../homebrew-tap}/Casks/duolight.rb"
if [ -f "$CASK" ]; then
  sed -i '' -e "s/^  version \".*\"/  version \"$VERSION\"/" -e "s/^  sha256 \".*\"/  sha256 \"$SHA\"/" "$CASK"
  echo "Updated $CASK"
else
  echo "No homebrew-tap here. Write in its Casks/duolight.rb: version \"$VERSION\", sha256 \"$SHA\""
fi
echo "OK -> $ZIP"
echo "Publish release v$VERSION with exactly this zip, dist/DuoLight.zip and dist/DuoLight.dmg. Then push the cask in homebrew-tap."
