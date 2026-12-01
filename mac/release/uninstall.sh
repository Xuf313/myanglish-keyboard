#!/usr/bin/env bash
set -euo pipefail
installed_app="$HOME/Library/Input Methods/Myanglish.app"
if [[ -x "$installed_app/Contents/MacOS/Myanglish" ]]; then
    "$installed_app/Contents/MacOS/Myanglish" --disable || true
fi
killall Myanglish 2>/dev/null || true
rm -rf "$installed_app"
echo "Myanglish removed."
