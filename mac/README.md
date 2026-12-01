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
| letters, `\`, `'` | add to underlined composition | start composition |
| Space | stays in composition | space |
| Enter | insert highlighted suggestion | Enter |
| 1–5 right after a letter | insert that suggestion | digit |
| other digits | type into composition | digit |
| Option + digit | type the digit | digit |
| ↑ ↓ | move highlight | arrow |
| Tab | insert exactly what was typed | Tab |
| `.` `,` | insert highlighted + `။` / `၊` | `.` `,` |
| other punctuation, ⌘/⌃ shortcuts | insert highlighted, then the key | the key |
| Esc | cancel | Esc |
| 한/A (Caps Lock) tap | insert highlighted, next keyboard | next keyboard (cycles through all) |
| 한/A (Caps Lock) hold | Caps Lock | Caps Lock |
| Backspace | edit composition | Backspace |
| ← → Home End Delete PageUp PageDown | ignored | the key |

`\Htet ny kg lah` keeps `Htet` in Latin letters.

## Signing

`build.sh` signs with a self-made "Myanglish Local Signing" certificate when it is in the keychain, so macOS keeps Input Monitoring across rebuilds (the permission is tied to the certificate, not to one build). Without it, builds are signed ad-hoc and the permission must be allowed again after each rebuild. Releases must be built on a Mac that has this certificate.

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
