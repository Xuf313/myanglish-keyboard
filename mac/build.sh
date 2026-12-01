#!/usr/bin/env bash
set -euo pipefail
mac_directory="$(cd "$(dirname "$0")" && pwd)"
repo_directory="$(dirname "$mac_directory")"
app_bundle="$mac_directory/build/Myanglish.app"

(cd "$repo_directory" && npm run build >/dev/null)
swift build -c release --package-path "$mac_directory"
binary_directory="$(swift build -c release --package-path "$mac_directory" --show-bin-path)"

rm -rf "$app_bundle"
mkdir -p "$app_bundle/Contents/MacOS" "$app_bundle/Contents/Resources"
cp "$binary_directory/Myanglish" "$app_bundle/Contents/MacOS/Myanglish"
cp "$mac_directory/Resources/Info.plist" "$app_bundle/Contents/Info.plist"
cp "$repo_directory/dist/myanglish-engine.js" "$repo_directory/dist/data.json" "$repo_directory/data/SOURCES.md" "$app_bundle/Contents/Resources/"
swift "$mac_directory/tools/make-icon.swift" "$app_bundle/Contents/Resources/icon.tiff"

codesign --force --sign - "$app_bundle"
codesign --verify --strict "$app_bundle"
plutil -lint "$app_bundle/Contents/Info.plist"
echo "built $app_bundle"
