#!/usr/bin/env bash
set -euo pipefail
mac_directory="$(cd "$(dirname "$0")" && pwd)"
repo_directory="$(dirname "$mac_directory")"
app_bundle="$mac_directory/build/Myanglish.app"

(cd "$repo_directory" && npm run build >/dev/null)
architectures=(--arch arm64 --arch x86_64)
swift build -c release --package-path "$mac_directory" "${architectures[@]}" 2>&1 | grep -v "x86_64 architecture is deprecated" || true
binary_directory="$(swift build -c release --package-path "$mac_directory" "${architectures[@]}" --show-bin-path)"
test -x "$binary_directory/Myanglish"

rm -rf "$app_bundle"
mkdir -p "$app_bundle/Contents/MacOS" "$app_bundle/Contents/Resources"
cp "$binary_directory/Myanglish" "$app_bundle/Contents/MacOS/Myanglish"
cp "$mac_directory/Resources/Info.plist" "$app_bundle/Contents/Info.plist"
cp "$repo_directory/dist/myanglish-engine.js" "$repo_directory/dist/data.json" "$repo_directory/data/SOURCES.md" "$app_bundle/Contents/Resources/"
swift "$mac_directory/tools/make-icon.swift" "$app_bundle/Contents/Resources/icon.tiff"

signing_identity="Myanglish Local Signing"
if security find-certificate -c "$signing_identity" >/dev/null 2>&1; then
    codesign --force --sign "$signing_identity" "$app_bundle"
    echo "signed with $signing_identity"
else
    codesign --force --sign - "$app_bundle"
    echo "signed ad-hoc (no $signing_identity certificate in the keychain)"
fi
codesign --verify --strict "$app_bundle"
plutil -lint "$app_bundle/Contents/Info.plist"
echo "built $app_bundle"
