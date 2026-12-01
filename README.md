# Myanglish Keyboard

Type Burmese the way you text — `bite sr dl` → ဗိုက်ဆာတယ်, `ny kg lah` → နေကောင်းလား — in any Mac app. Free, offline, nothing you type leaves your Mac.

## Install (macOS 13 or newer, Apple Silicon or Intel)

Open Terminal and run:

```bash
curl -fsSL https://github.com/Xuf313/myanglish-keyboard/releases/latest/download/install.sh | bash
```

Then turn it on once: **System Settings → Keyboard → Input Sources → Edit → + → search "Myanglish" → Add**, and pick Myanglish from the input menu in the menu bar.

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
| 한/A (Caps Lock) | switches between Burmese and English typing inside Myanglish |
| `\word` | keeps that word in English letters |

## Uninstall

```bash
curl -fsSL https://github.com/Xuf313/myanglish-keyboard/releases/latest/download/uninstall.sh | bash
```

## Build from source

See [mac/README.md](mac/README.md).

## Licence

Code: MIT ([LICENSE](LICENSE)). Dictionary data includes myG2P (Ye Kyaw Thu et al.), CC BY-NC-SA 4.0 — free to share, not for sale. Details in [data/SOURCES.md](data/SOURCES.md).
