#!/usr/bin/env bash
set -euo pipefail
mac_directory="$(cd "$(dirname "$0")" && pwd)"
release_directory="$mac_directory/build/release"

"$mac_directory/build.sh"
rm -rf "$release_directory"
mkdir -p "$release_directory"
ditto -c -k --keepParent "$mac_directory/build/Myanglish.app" "$release_directory/Myanglish.zip"
cp "$mac_directory/release/install.sh" "$mac_directory/release/uninstall.sh" "$release_directory/"
version="$(/usr/libexec/PlistBuddy -c "Print CFBundleShortVersionString" "$mac_directory/Resources/Info.plist")"
echo "release v$version ready in $release_directory:"
(cd "$release_directory" && shasum -a 256 Myanglish.zip install.sh uninstall.sh)
