#!/usr/bin/env bash
set -euo pipefail
mac_directory="$(cd "$(dirname "$0")" && pwd)"
swift "$mac_directory/tools/input-source.swift" disable || true
killall Myanglish 2>/dev/null || true
rm -rf "$HOME/Library/Input Methods/Myanglish.app"
echo "Myanglish removed."
