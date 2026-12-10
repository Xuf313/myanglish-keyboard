# Myanglish Keyboard for Windows — Design

Date: 2026-12-09 (approved 2026-12-11; typing rules updated to Mac 1.7)

## Intent

Bring the Myanglish keyboard (type Burmese the way people text: `bite sr dl` → ဗိုက်ဆာတယ်) to Windows, so Windows users get the same keyboard Mac users have in version 1.7, in any Windows app. Windows users are a large share of Burmese chat users, and the user wants them served without asking anyone to pay.

The project's existing spec (`docs/superpowers/specs/2026-11-30-myanglish-keyboard-design.md`) defines the conversion engine and the typing rules; this document covers only what is new for Windows.

## Goals

- A real Windows keyboard: listed in Settings → Time & Language → Language & region, switched with Win + Space like any other keyboard, working in any app that accepts typed text.
- Identical behaviour to Mac 1.7: same engine, same dictionary and data, same typing rules (below), same suggestion row, same English detection.
- Completely free to build, install and use: built by GitHub Actions on GitHub's Windows machines (free for this public repository), installed from a GitHub release.
- One engine for every platform: dictionary and rule fixes made once reach Mac, Windows and the website together.

## Non-goals

- Windows 7 and 8. Target Windows 10 (version 1809 or later) and Windows 11.
- Paid code signing, the Microsoft Store, touch-keyboard layouts.
- A browser extension (paused earlier; see project memory).
- Any change to Mac behaviour.

## Anti-goals

- Anything that costs the user or their users money.
- Network access or telemetry of any kind; nothing typed leaves the PC.
- Behaviour that looks like a keylogger to users or antivirus: no global keyboard hooks, no background key-watching process. Keys arrive only through Windows' own keyboard framework while Myanglish is the selected keyboard.

## Constraints

- No Windows machine is available to the builder. All building and automated testing happens on GitHub Actions `windows-latest`; manual testing is done by a friend of the user on a real Windows PC, reporting back with screenshots.
- The repository is public on GitHub (`Xuf313/myanglish-keyboard`); releases are published there. Windows release assets go into the same GitHub releases as the Mac ones.
- Dictionary data includes myG2P (CC BY-NC-SA 4.0): the installer must carry `data/SOURCES.md` and the licence notice, and the product stays free.
- Code style for the whole project: no comments, meaningful variable names.

## Approaches considered

**A. Real Windows keyboard on the Text Services Framework (CHOSEN).** A C++ text input processor (TIP) registered for the Burmese language, running the existing JavaScript engine inside an embedded JavaScript runtime. It behaves like a native keyboard and shares the engine with the Mac. Most work; needs administrator permission once to install.

**B. Background app with a global keyboard hook.** Simpler and installs without admin, but it isn't a keyboard (absent from Settings), breaks in some apps, fakes Backspaces, and antivirus tools commonly flag key-watching programs. Rejected for trust and reliability.

**C. Rewrite the engine natively (C#/C++).** Two engines to keep identical; every dictionary or rule change made twice. Rejected.

The user chose A.

## Decided parts of the how

### Shared logic stays in JavaScript

- The Windows keyboard runs `dist/myanglish-engine.js` and `dist/data.json` unchanged, in **QuickJS** (MIT licence; pin an exact release).
- **One shared conversion helper** (builder's call, 2026-12-09): the engine and dictionary load once, in a small 64-bit helper program (`MyanglishEngine.exe`) that the keyboard DLL starts on first use and talks to over a local named pipe, instead of loading the 2.4 MB dictionary into every app. The helper only converts text and answers the composer: it never sees keys except the ones the keyboard DLL forwards while Myanglish is the selected keyboard, it has no window, no network access, and it exits when no keyboard instance has used it for a while. Both the 64-bit and 32-bit DLLs use the same helper. If the helper can't be reached, the keyboard passes every key through so typing never breaks. The engine is created with the same `createEngine(data, { isEnglishWord })` call the Mac uses.
- The key-handling rules are the reference `test-page/src/composer.js`, run inside QuickJS as well, so Windows cannot drift from the test page. The Mac keeps its Swift port.
- The "what to change in the document" rules get a JavaScript planner next to `composer.js` (`test-page/src/planner.js`), tested in Node and run in QuickJS on Windows: insert typed letters, replace the typed word with the chosen text, rewrite the typed word on Backspace, replace the finished word before the caret when Backspace reopens it, change nothing when the typing is kept. Unlike the Mac (where Chromium apps receive keys an input method already handled), a TSF keyboard that eats a key keeps it from the app, so on Windows Myanglish makes every edit itself in its edit session and eats the key.
- `isEnglishWord` on Windows uses the **Windows Spell Checking API** (`ISpellCheckerFactory` / `ISpellChecker`, language `en-US`); if that language isn't available, it returns false and the built-in word list still applies.

### Typing rules (identical to Mac 1.7)

- Letters, `\` and `'` start or extend the typed word. Typing is word by word (`2026-12-09-word-by-word-design.md`): Space chooses the highlighted Burmese word with no space, or keeps an English word and types the space; the last three words guide the next.
- Typed letters go **straight into the document as plain text, with no underline**. Choosing a suggestion replaces exactly those letters with the Burmese. If the user doesn't choose, the letters stay.
- Choose with **Space** (the highlighted suggestion), **1–5** typed right after a letter when that suggestion exists (otherwise the digit is typed, `hello1`), or a **click**. **Enter** and **Caps Lock** keep the letters; Enter on English (no suggestions) also acts as a normal Enter. An English word finished right after Burmese text gets a space in front. Letters typed with Caps Lock on stay lowercase; Shift makes capitals.
- Digits with nothing typed are typed; **Alt + digit** always types the digit.
- **← → ↑ ↓** move the highlight. Home, End, Delete, Page Up and Page Down are ignored while a word is being typed.
- **Backspace** deletes the last typed letter. Right after a finished word (a pick, or a kept word plus one space or mark) it reopens that word with its suggestions, only if the text before the caret still matches.
- Tab, Esc, punctuation, Ctrl/Win shortcuts and clicking elsewhere keep the typed text and then reach the app as usual. `.` and `,` typed right after a chosen Burmese word become ။ and ၊.
- English words get no suggestion window at all; after an English word, words valid in both languages stay English too.
- If the caret moves away mid-word (mouse click, another program changing the text), Myanglish stops composing and leaves the text alone; it must never replace text it didn't type.

### Writing into the document

- All document changes happen in TSF edit sessions. Myanglish remembers the typed word's position as a TSF range anchored at the start of the word (not as a character offset), so replacement stays correct when the app reflows text.
- Where an app doesn't let Myanglish read the selection or write outside a composition, fall back to a normal TSF composition (the app will underline it). This fallback is per text field, automatic, and silent.

### Suggestion window

- A small borderless popup that never takes focus (`WS_EX_NOACTIVATE | WS_EX_TOOLWINDOW | WS_EX_TOPMOST`), styled like the Mac row: one horizontal row, numbers in small grey text, Burmese in the **Myanmar Text** font (ships with Windows 10+), a light highlight on the current choice, clickable.
- Placed just under the start of the typed word (position from TSF's `ITfContextView::GetTextExt`), flipped above when it would go off the bottom of the screen, clamped to the screen edges; follows per-monitor DPI scaling and light/dark mode.

### Registration and install

- Registered as a TSF keyboard (`GUID_TFCAT_TIP_KEYBOARD`) under the **Burmese (Myanmar)** language, LANGID `0x0455`, display name **Myanglish**. Windows' own Win + Space / language menu switches to and from it.
- **Keys Myanglish lets through** (digits, punctuation, symbols, Alt + digit) come out from the **US English layout** (registered as the profile's substitute layout, `00000409`), matching ABC on the Mac, never as Burmese digits (builder's call, 2026-12-09).
- **Microsoft's Myanmar keyboard** (builder's call, 2026-12-09): if the installer has to add the Burmese language for the user, it removes Microsoft's Myanmar keyboard from that language, so Win + Space reaches Myanglish rather than a Burmese-script layout. If the user already had Burmese, their keyboards are left as they were. The installer records whether it added the language; the uninstaller removes Burmese only in that case.
- Both a **64-bit and a 32-bit** DLL, so it works in 32-bit apps too.
- Installer: **Inno Setup** (free), built in CI, producing `Myanglish-Setup.exe`. It installs to `Program Files\Myanglish`, registers both DLLs, adds the Burmese language keyboard for the installing user if it isn't there, and includes `SOURCES.md` and the licences. The uninstaller removes all of it. Admin permission is requested once. The installer is unsigned at first; Windows SmartScreen shows "Windows protected your PC" and users choose More info → Run anyway (the website says so).

### Code signing (user's decision, 2026-12-09)

- Windows 11's **Smart App Control** blocks unsigned installers and unsigned DLLs outright, with no "Run anyway". To serve those users for free, the user applies for **free open-source code signing from SignPath Foundation**. Approval isn't guaranteed (the bundled myG2P data is non-commercial, which may matter to them).
- Until signing is approved, builds and releases are **unsigned**. The website and README state the limitation: PCs with Smart App Control turned on can't install Myanglish yet.
- The CI is built so a signing step (SignPath's GitHub Actions integration) can be added later without restructuring: binaries and installer are produced as separate artifacts, with the installer packaged after a hook where signing would run.

### Building, testing, releasing

- Sources live in `windows/` (CMake project, MSVC). GitHub Actions on `windows-latest` builds both DLLs, the helper and the installer on every push touching `windows/`, the engine or data, and runs the tests. `dist/` is not committed, so CI first runs `npm ci` and `npm run build` to produce the engine bundle, data and parity file.
- Automated tests in CI:
  - the QuickJS bridge returns exactly the Node engine's suggestions for every input in `dist/parity.json` (same parity test the Mac has), with the engine created without `isEnglishWord`, as the parity file is;
  - key mapping from Windows virtual keys to the composer's key names (Enter, Tab, Backspace, arrows, Ctrl → "Shortcut", Alt + digit → "Alt+N");
  - suggestion-window placement (same cases as the Mac `PanelPlacement` tests);
  - the shared JS composer and planner, in Node, as today.
- Manual testing by the user's friend, per build, with a written checklist and screenshots: install, add the keyboard, type the checklist in Notepad, WordPad or Word, Chrome (a chat site), and one desktop chat app; uninstall.
- Release: when a GitHub release is created, a workflow builds `Myanglish-Setup.exe` and attaches it to that release. The website and README get a Windows install section.

## Left to the builder

- COM and TSF boilerplate details, GUID values, class layout and folder structure inside `windows/`.
- How QuickJS is brought in (vendored source or CMake fetch) and how the JS files and data are located at run time.
- Whether to also build ARM64 (nice to have; only if it costs little in CI).
- The C++ test framework.
- The Inno Setup script details and the installer's wording.
- The exact manual test checklist for the friend.
