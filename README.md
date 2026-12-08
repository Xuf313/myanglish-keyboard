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
2. Optional: to switch with Caps Lock, turn on the system's own **Use the Caps Lock key to switch to and from ABC** in Input Sources → Edit. macOS leaves Myanglish out of that switch, so use **Ctrl + Space** (switches between your last two keyboards) or the input menu to reach Myanglish.

Myanglish needs no special permissions. From 1.2 on it no longer uses Input Monitoring; you can remove it from **Privacy & Security → Input Monitoring** if you allowed it before.

The app is free and not signed with a paid Apple certificate, which is why it installs from Terminal instead of a download page.

## Use

Type Myanglish; suggestions appear under the cursor.

| Key | Does |
|---|---|
| Space | keeps composing (spaces between words are fine) |
| Enter / click | chooses the highlighted (or clicked) suggestion |
| 1–5 right after a letter | chooses that suggestion |
| digits after a space or digit | type the digit (`nga 5 yauk`) |
| Option + digit | always types the digit (`m2`) |
| ← → ↑ ↓ | move the highlight |
| English words | common English words and sentences stay English (first suggestion = what you typed) |
| anything else | if you don't choose, what you typed stays in English letters |
| `.` `,` | right after a word you chose, become `။` / `၊` |
| Esc | closes the suggestions, keeps what you typed |
| Caps Lock | handled by macOS (see step 2 above) |
| Ctrl + Space | switches between your last two keyboards, Myanglish included |
| `\word` | keeps that word in English letters |

## Uninstall

```bash
curl -fsSL https://github.com/Xuf313/myanglish-keyboard/releases/latest/download/uninstall.sh | bash
```

## Build from source

See [mac/README.md](mac/README.md).

## Licence

Code: MIT ([LICENSE](LICENSE)). Dictionary data includes myG2P (Ye Kyaw Thu et al.), CC BY-NC-SA 4.0 — free to share, not for sale. Details in [data/SOURCES.md](data/SOURCES.md).
