# Myanglish Keyboard

Type Burmese the way you text — `bite sr dl` → ဗိုက်ဆာတယ်, `ny kg lah` → နေကောင်းလား — in any Mac app. Free, offline, nothing you type leaves your Mac.

Website with a live demo: https://xuf313.github.io/myanglish-keyboard/

## Install (macOS 13 or newer, Apple Silicon or Intel)

Open Terminal and run:

```bash
curl -fsSL https://github.com/Xuf313/myanglish-keyboard/releases/latest/download/install.sh | bash
```

Then, once:

1. **System Settings → Keyboard → Input Sources → Edit → + → search "Myanglish" → Add**, and pick Myanglish from the input menu in the menu bar.
2. To switch with the 한/A (Caps Lock) key: allow Myanglish in **Privacy & Security → Input Monitoring** (it only reacts to that one key; nothing is stored or sent), and turn off the system's own 한/A / Caps Lock switching option in Input Sources → Edit.

Updates from 1.1 on keep the Input Monitoring permission. Coming from 1.0, allow it once more after updating.

The app is free and not signed with a paid Apple certificate, which is why it installs from Terminal instead of a download page.

## Use

Type Myanglish; suggestions appear under the cursor.

| Key | Does |
|---|---|
| Space | keeps composing (spaces between words are fine) |
| Enter | inserts the highlighted suggestion |
| 1–5 right after a letter | inserts that suggestion |
| digits after a space or digit | type the digit (`nga 5 yauk`) |
| Option + digit | always types the digit (`m2`) |
| ↑ ↓ | moves the highlight |
| Tab | inserts exactly what you typed |
| `.` `,` | inserts the suggestion plus `။` / `၊` |
| Esc | cancels |
| 한/A (Caps Lock) | tap: next keyboard, cycling through all your keyboards (e.g. ABC → Korean → Myanglish → ABC); hold: Caps Lock |
| `\word` | keeps that word in English letters |

## Uninstall

```bash
curl -fsSL https://github.com/Xuf313/myanglish-keyboard/releases/latest/download/uninstall.sh | bash
```

## Build from source

See [mac/README.md](mac/README.md).

## Licence

Code: MIT ([LICENSE](LICENSE)). Dictionary data includes myG2P (Ye Kyaw Thu et al.), CC BY-NC-SA 4.0 — free to share, not for sale. Details in [data/SOURCES.md](data/SOURCES.md).
