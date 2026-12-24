#!/bin/bash
# Packs DuoLight for a GitHub release and updates the Homebrew cask to match.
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
cp "$ZIP" dist/DuoLight.zip   # the same file, with the name the website links to
SHA="$(shasum -a 256 "$ZIP" | cut -d' ' -f1)"
sed -i '' -e "s/^  version \".*\"/  version \"$VERSION\"/" -e "s/^  sha256 \".*\"/  sha256 \"$SHA\"/" Casks/duolight.rb
echo "OK -> $ZIP"
echo "Commit Casks/duolight.rb, push, then publish release v$VERSION with exactly this zip, and dist/DuoLight.zip too."
