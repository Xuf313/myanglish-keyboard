#!/usr/bin/env bash
set -euo pipefail
mac_directory="$(cd "$(dirname "$0")" && pwd)"
install_directory="$HOME/Library/Input Methods"
installed_app="$install_directory/Myanglish.app"

"$mac_directory/build.sh"
killall Myanglish 2>/dev/null || true
mkdir -p "$install_directory"
rm -rf "$installed_app"
cp -R "$mac_directory/build/Myanglish.app" "$installed_app"

input_source=("swift" "$mac_directory/tools/input-source.swift")
"$installed_app/Contents/MacOS/Myanglish" --register
open "$installed_app"
status="$("${input_source[@]}" status 2>/dev/null || true)"
echo "$status"
if [[ "$status" == *"enabled=true"* ]]; then
    echo "Myanglish installed and enabled. Pick it from the input menu in the menu bar."
else
    echo "Myanglish installed. Add it once: System Settings → Keyboard → Input Sources → Edit → + → search Myanglish → Add."
    echo "If it is not listed, log out and back in first."
fi
echo "For the 한/A (Caps Lock) key to switch keyboards:"
echo "  1. Allow Myanglish in System Settings > Privacy & Security > Input Monitoring."
echo "  2. Turn off the system's own 한/A (Caps Lock) option in Keyboard > Input Sources > Edit, so the two do not fight."
