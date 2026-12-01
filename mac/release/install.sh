#!/usr/bin/env bash
set -euo pipefail
download_url="${MYANGLISH_DOWNLOAD_URL:-https://github.com/Xuf313/myanglish-keyboard/releases/latest/download/Myanglish.zip}"
install_directory="$HOME/Library/Input Methods"
installed_app="$install_directory/Myanglish.app"

macos_major="$(sw_vers -productVersion | cut -d. -f1)"
if (( macos_major < 13 )); then
    echo "Myanglish needs macOS 13 or newer."
    exit 1
fi

work_directory="$(mktemp -d)"
trap 'rm -rf "$work_directory"' EXIT

echo "Downloading Myanglish..."
curl -fsSL "$download_url" -o "$work_directory/Myanglish.zip"
ditto -x -k "$work_directory/Myanglish.zip" "$work_directory"
test -d "$work_directory/Myanglish.app"

killall Myanglish 2>/dev/null || true
mkdir -p "$install_directory"
rm -rf "$installed_app"
ditto "$work_directory/Myanglish.app" "$installed_app"
xattr -dr com.apple.quarantine "$installed_app" 2>/dev/null || true
"$installed_app/Contents/MacOS/Myanglish" --register
open "$installed_app"

echo
echo "Myanglish is installed."
echo "Turn it on once: System Settings > Keyboard > Input Sources > Edit > + > search \"Myanglish\" > Add."
echo "Then pick Myanglish from the input menu in the menu bar."
echo "For the 한/A (Caps Lock) key to switch keyboards:"
echo "  1. Allow Myanglish in System Settings > Privacy & Security > Input Monitoring."
echo "  2. Turn off the system's own 한/A (Caps Lock) option in Keyboard > Input Sources > Edit, so the two do not fight."
