# Myanglish keyboard for macOS

Type Myanglish (`bite sr dl`) in any app and get Burmese Unicode (`ဗိုက်ဆာတယ်`). Runs offline; free; no Apple Developer account.

## Install

Needs Xcode (App Store) and Node.

```bash
mac/install.sh
```

Builds `mac/build/Myanglish.app`, ad-hoc signs it, copies it to `~/Library/Input Methods`, and registers it. Then add it once:
System Settings → Keyboard → Input Sources → Edit → + → search "Myanglish" → Add. Pick it from the input menu in the menu bar.

If it is not listed, log out and back in. If typing stays Latin after selecting it, run `open ~/Library/Input\ Methods/Myanglish.app` once.

Reinstalling after changes: run `mac/install.sh` again (it restarts the running copy).

## Uninstall

```bash
mac/release/uninstall.sh
```

## Keys

| Key | While composing | Nothing composed |
|---|---|---|
| letters, `\`, `'` | typed straight into the app (no underline) | start composing |
| Space | choose highlighted Burmese (no space); English: keep it and type the space | space |
| Enter | keep the letters (English: also Enter) | Enter |
| click | choose that suggestion | — |
| 1–5 right after a letter | choose that suggestion if it exists, else type the digit | digit |
| other digits | typed after the word | digit |
| Option + digit | type the digit | digit |
| ← → ↑ ↓ | move highlight | arrow |
| anything else | keep what was typed, then the key | the key |
| `.` `,` | keep what was typed, then the key | `။` / `၊` right after a chosen word, else `.` `,` |
| other punctuation, ⌘/⌃ shortcuts | insert highlighted, then the key | the key |
| Caps Lock | handled by macOS; switching keyboards inserts the highlighted suggestion first | handled by macOS |
| Backspace | edit composition | right after a finished word: reopen it with suggestions; else Backspace |
| ← → Home End Delete PageUp PageDown | ignored | the key |

`\Htet` keeps `Htet` in Latin letters. The last three finished words guide the next one (`a` then `yan` → အရမ်း).

## Release

```bash
mac/release.sh
```

Builds a universal app and writes `Myanglish.zip`, `install.sh` and `uninstall.sh` to `mac/build/release/`. Attach all three to a GitHub release; the root README's install command downloads them from the latest release.

## Website

`site/` holds the website (live demo, install steps). `npm run build` writes it to `dist/site/`; `.github/workflows/pages.yml` publishes it to GitHub Pages on every push to `master` (the repository must be public, and Pages set to "GitHub Actions" in Settings → Pages).

## Develop

```bash
npm run build
npm test
swift test --package-path mac
mac/build.sh
```

## Data licence

The bundled dictionary includes myG2P data, CC BY-NC-SA 4.0 — see `data/SOURCES.md` (copied into the app). Non-commercial use only.
