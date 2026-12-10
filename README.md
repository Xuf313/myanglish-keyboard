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

## Windows (beta, Windows 10 1809+ and Windows 11)

1. Download **Myanglish-Setup.exe** from the [releases page](https://github.com/Xuf313/myanglish-keyboard/releases) and open it.
2. Windows shows **"Windows protected your PC"** because the installer isn't signed yet: click **More info → Run anyway**, then allow the administrator prompt.
3. Press **Win + Space** and pick **Myanglish** (under Burmese).

PCs with **Smart App Control** turned on can't install unsigned apps, so they can't install Myanglish until it is signed. To remove Myanglish: Settings → Apps → Installed apps → Myanglish → Uninstall. Typing works the same as on the Mac; Alt + digit isn't available on Windows.

## Use

Type one Myanglish word at a time; suggestions appear under the cursor.

| Key | Does |
|---|---|
| Space | chooses the highlighted Burmese word, with no space after it; after an English word, types the space (and adds one before it if it follows Burmese) |
| Space again | a real space between Burmese words |
| Enter | keeps the word in English letters (after English, a normal Enter) |
| 1–5 right after a letter / click | chooses that suggestion (no such suggestion, e.g. after English: types the digit, `hello1`) |
| digits with nothing typed | type the digit (`nga 5 yauk`) |
| Option + digit | always types the digit (`m2`) |
| Backspace back into a word | reopens it with its suggestions (after a pick it brings back the letters you typed) |
| ← → ↑ ↓ | move the highlight |
| English words | stay English with no suggestions; after an English word, words like `go` or `me` stay English too |
| Tab, Esc, other punctuation | keep the word in English letters |
| `.` `,` | right after a word you chose, become `။` / `၊` |
| Caps Lock | while typing a word, keeps it in English letters (like Enter, never sends); otherwise handled by macOS (see step 2 above) |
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
