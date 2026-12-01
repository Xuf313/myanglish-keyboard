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
"${input_source[@]}" register "$installed_app"
if "${input_source[@]}" enable && "${input_source[@]}" status; then
    echo "Myanglish installed. Switch to it from the input menu in the menu bar."
else
    echo "Installed to $installed_app but macOS has not listed it yet."
    echo "Log out and back in, then: System Settings → Keyboard → Input Sources → Edit → + → Burmese → Myanglish."
fi
