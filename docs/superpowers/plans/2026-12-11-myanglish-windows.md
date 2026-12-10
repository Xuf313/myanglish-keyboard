# Myanglish for Windows Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A free Windows 10/11 keyboard (TSF text input processor) that types Myanglish exactly like Mac 1.7, built and tested on GitHub Actions and shipped as `Myanglish-Setup.exe`.

**Architecture:** Typing rules and document edits are decided in JavaScript (the existing engine and composer, plus a new planner and a session protocol), bundled into `dist/myanglish-windows.js` and run by one shared helper `MyanglishEngine.exe` (QuickJS) that keyboard DLLs reach over a named pipe with one JSON line per request. The C++ keyboard DLL only maps keys, asks the helper, applies the returned edits in TSF edit sessions and draws the suggestion row.

**Tech Stack:** C++20, MSVC (Visual Studio 2022), CMake ≥ 3.22, quickjs-ng v0.18.0, nlohmann/json v3.12.0, doctest v2.5.3 (all via CMake FetchContent, pinned tags), Windows TSF, Win32/GDI, Windows Spell Checking API, Inno Setup 6.7.1, GitHub Actions `windows-2022`. JS side: Node `node:test`, esbuild.

**Spec:** `docs/superpowers/specs/2026-12-09-myanglish-windows-design.md` (typing rules: `2026-12-09-word-by-word-design.md`)

## Global Constraints

- Windows 10 1809+ and Windows 11; x64 and x86 DLLs; helper is x64 only.
- Free: no paid services, no network access, no telemetry, no keyboard hooks.
- Comment-free code, meaningful names (whole project).
- Engine, data and composer are not forked: Windows runs `dist/myanglish-engine.js` logic via the bundled `dist/myanglish-windows.js`, built from `engine/src`, `test-page/src/composer.js`, `test-page/src/planner.js`, `windows/js/session.js`.
- Language: Burmese, LANGID `0x0455`; substitute layout `00000409`; display name `Myanglish`.
- Install: `Program Files\Myanglish\` with `MyanglishEngine.exe`, `myanglish-windows.js`, `data.json`, `x64\MyanglishTip.dll`, `x86\MyanglishTip.dll`, `SOURCES.md`, `LICENSE`.
- If the helper can't be reached, every key passes through to the app.
- Unsigned builds; the CI keeps a separate step where signing will go.

## Review Focus

- QuickJS speed: a keystroke must answer in under 50 ms on CI hardware (QuickJS is far slower than V8). Pinned by the perf test in Task 4.
- Elevated apps, low-integrity and AppContainer apps (Start search, Store apps) must not break typing: the pipe ACL allows them, and when the helper can't be started from such a process, keys pass through. Pinned in Task 5 (ACL string test) and Task 7 (pass-through when no helper).
- Caret moved by mouse mid-word: Myanglish must stop and never replace text it didn't type. Pinned in Task 7 (`caret moved ends the word` E2E case).
- Backspace reopen when the text before the caret doesn't match (cursor elsewhere): normal Backspace. Pinned in Task 2 (session `before` mismatch test).
- Two apps typing at once share one helper: sessions must not mix. Pinned in Task 2 (two sessions test) and Task 5 (two pipe clients test).

---

### Task 1: JS planner (Windows document edits)

**Files:**
- Create: `test-page/src/planner.js`
- Test: `test-page/test/planner.test.js`

**Interfaces:**
- Consumes: composer state `{ committed, composition, candidates, highlight, passThrough, reopened }` from `test-page/src/composer.js`.
- Produces: `planEdits(typedBefore: string, key: string, state) -> Edit[]` where `Edit` is `{ type: 'insert', text }`, `{ type: 'replaceTyped', text }` or `{ type: 'replaceBeforeCaret', count, text }` (`count` in UTF-16 units); `keyGoesToApp(edits, state) -> boolean` (= `state.passThrough`).

Rules (Windows eats keys, so Myanglish makes every edit itself):
- `typedBefore === ''`: `reopened` non-empty → `[replaceBeforeCaret(reopened.length, composition)]`; else composition → `[insert(composition)]`; else committed → `[insert(committed)]`; else `[]`.
- `key === 'Backspace'` → `[replaceTyped(state.composition)]`.
- composition non-empty: starts with `typedBefore` → `[insert(rest)]`, else `[replaceTyped(composition)]`.
- composition empty: committed empty or equal to `typedBefore` → `[]`, else `[replaceTyped(committed)]`.

- [ ] **Step 1: Failing tests** — `letter starts by inserting`, `next letter inserts only itself`, `space pick replaces the typed word` (`zay` → `replaceTyped('ဈေး')`), `english space keeps text and lets the key through` (edits `[]`, `keyGoesToApp` true), `backspace rewrites the typed word` (`zay`→`za`: `replaceTyped('za')`), `backspace on last letter clears it` (`replaceTyped('')`), `reopen replaces before the caret` (`reopened 'ဈေး'` → `replaceBeforeCaret(3,'zay')`), `auto space english after burmese` (committed `' ok'`, typed `ok` → `replaceTyped(' ok')`), `burmese mark with nothing typed inserts it` (`insert('။')`).
- [ ] **Step 2:** `node --test test-page/test/planner.test.js` → fails (module missing).
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** `npm test` → all pass.
- [ ] **Step 5:** Commit `feat(windows): JS planner for document edits`.

### Task 2: JS session protocol and Windows bundle

**Files:**
- Create: `windows/js/session.js`, `windows/js/session.test.js`
- Modify: `scripts/bundle.mjs` (second bundle), `package.json` build unchanged (bundle script already runs)

**Interfaces:**
- Consumes: `createEngine`, `createComposer`, `planEdits`, `keyGoesToApp`.
- Produces: `createSessions(engine) -> { request(json: string) -> string }` and, in the bundle, global `MyanglishWindows = { start(dataText: string, isEnglishWord: (w) => boolean), request(json: string) -> string, convert(text: string) -> string }` (`convert` returns the JSON array of candidate texts, for the parity test) (IIFE, `globalName: 'MyanglishWindows'`, `dist/myanglish-windows.js`, target `es2022`).
- Request lines: `{ op: 'key', session, key, before }`, `{ op: 'pick', session, index }`, `{ op: 'end', session }`, `{ op: 'close', session }`. `before` = up to 32 UTF-16 units before the caret, sent only when nothing is being typed.
- Response: `{ edits, keyToApp, composition, candidates, highlight }`. Unknown session → created on first use. Errors → `{ error: string, keyToApp: true, edits: [] }`.
- `key` op: when not composing, `noteTextBeforeCursor(before.slice(-1))`; if `key === 'Backspace'` and `reopenText()` is set and `before` doesn't end with it → `forgetFinishedWord()`. Then `typedBefore = composition`, `handleKey`, `planEdits`.
- `end` → composer `flush()` without edits (text stays) and `forgetFinishedWord()`. `close` → delete the session.

- [ ] **Step 1: Failing tests** — `typing zay space gives a replace edit`, `two sessions keep separate words`, `backspace reopens when before matches` (`before: 'ဈေး'`), `backspace is normal when before does not match` (`before: 'abc'` → `keyToApp` true, no edits), `english after burmese text gets a space` (`before: 'ကျွန်တော်'`, `ok ` → `replaceTyped(' ok')`), `pick by index`, `end keeps text and forgets`, `bad json answers with keyToApp`.
- [ ] **Step 2:** `node --test windows/js` → fails.
- [ ] **Step 3:** Implement session.js; add the bundle to `scripts/bundle.mjs`.
- [ ] **Step 4:** `npm test` and `npm run build` → `dist/myanglish-windows.js` exists; a Node smoke test evaluates the bundle with `vm` and runs one request.
- [ ] **Step 5:** Commit `feat(windows): session protocol and Windows bundle`.

### Task 3: CMake skeleton, CI workflow, key mapping

**Files:**
- Create: `windows/CMakeLists.txt`, `windows/common/KeyMap.h/.cpp`, `windows/tests/KeyMapTests.cpp`, `windows/tests/main.cpp`, `.github/workflows/windows.yml`

**Interfaces:**
- Produces: static lib `myanglish_common`; `std::wstring composerKey(unsigned virtualKey, wchar_t character, bool control, bool alt, bool shift, bool capsLock)` returning `L"Enter"`, `L"Tab"`, `L"Escape"`, `L"Backspace"`, `L"Delete"`, `L"ArrowLeft/Right/Up/Down"`, `L"Home"`, `L"End"`, `L"PageUp"`, `L"PageDown"`, `L"CapsLock"` (VK_CAPITAL), `L"Shortcut"` (Ctrl or Win held), `L"Alt+N"` (Alt + VK `0`–`9`), the character (lowercased when Caps Lock on and Shift up), else `L"Unidentified"`. `character` comes from `ToUnicodeEx` with the US layout `00000409`.
- Workflow `windows.yml`: on push/PR touching `windows/**`, `engine/**`, `data/**`, `test-page/src/**`, `scripts/**`; on `release: published`. Job on `windows-2022`: checkout, Node 22, `npm ci`, `npm run build`, `npm test`, configure+build x64 and Win32 (`cmake -A x64|Win32`), `ctest` on x64, upload artifacts.

- [ ] **Step 1: Failing tests** — `enter`, `ctrl is shortcut`, `alt digit`, `caps lock key`, `caps lock lowercases letters`, `shift keeps capitals`, `unknown is unidentified`.
- [ ] **Step 2:** push → CI fails on missing sources (or build locally impossible; CI is the runner).
- [ ] **Step 3:** Implement; FetchContent doctest v2.5.3.
- [ ] **Step 4:** CI green.
- [ ] **Step 5:** Commit `feat(windows): CMake, CI and key mapping`.

### Task 4: QuickJS host, spell check, parity and speed

**Files:**
- Create: `windows/engine/JsHost.h/.cpp`, `windows/engine/SpellCheck.h/.cpp`, `windows/tests/JsHostTests.cpp`

**Interfaces:**
- Produces: `class JsHost { public: JsHost(const std::filesystem::path& bundle, const std::filesystem::path& data, std::function<bool(const std::string&)> isEnglishWord); std::string request(const std::string& json); }` (UTF-8 in/out; one QuickJS runtime; not thread-safe, callers serialise). `class SpellCheck { public: SpellCheck(); bool isEnglishWord(const std::string& utf8Word); }` (en-US; false if unavailable).
- Test-only: a `parity` request helper is not needed — tests call `request` with `{op:'key'...}`; parity uses a second global `MyanglishWindows.convert(text) -> json` exported by the bundle for tests.

- [ ] **Step 1: Failing tests** — `parity with node for every dist/parity.json entry` (engine without `isEnglishWord`, compares candidate texts exactly), `zay space picks ဈေး through request`, `keystroke speed` (type `kyay zu tin bar dl hello how are you nga 5 yauk` key by key with spaces; every request < 50 ms, measured with `steady_clock`), `spell check says hello is english and zay is not` (skip if en-US unavailable).
- [ ] **Step 2–4:** implement; CI green. If speed fails, first try QuickJS bytecode precompilation of the bundle, then caching; do not change the engine.
- [ ] **Step 5:** Commit `feat(windows): QuickJS host with parity and speed tests`.

### Task 5: Helper exe and named pipe

**Files:**
- Create: `windows/common/Pipe.h/.cpp`, `windows/engine/PipeServer.h/.cpp`, `windows/engine/main.cpp`, `windows/tests/PipeTests.cpp`

**Interfaces:**
- Produces: `std::wstring enginePipeName()` → `\\.\pipe\Myanglish.Engine.<sessionId>` (`ProcessIdToSessionId`); `std::wstring enginePipeSecurity(const std::wstring& userSid)` → `D:(A;;GRGW;;;<sid>)(A;;GRGW;;;SY)(A;;GRGW;;;BA)(A;;GRGW;;;AC)S:(ML;;NW;;;LW)`; `class PipeClient { bool connect(DWORD timeoutMs); std::optional<std::string> roundTrip(const std::string& line, DWORD timeoutMs); }`; framing = one UTF-8 JSON object per line (`\n`).
- `MyanglishEngine.exe`: single instance per session (named mutex `Local\Myanglish.Engine`), loads `myanglish-windows.js` and `data.json` from its own folder, one thread per client, JS calls under one mutex, exits after 10 minutes with no clients, `--selftest` prints one conversion and exits 0.

- [ ] **Step 1: Failing tests** — `pipe name has session id`, `security string has user and app containers`, `helper answers a key request` (start exe from build dir, connect, `zay`+space → `ဈေး`), `two clients keep separate words`, `second helper exits because one runs`.
- [ ] **Step 2–4:** implement; CI green.
- [ ] **Step 5:** Commit `feat(windows): engine helper over a named pipe`.

### Task 6: TSF keyboard DLL and registration

**Files:**
- Create: `windows/tip/Guids.h`, `Dll.cpp`, `MyanglishTip.def`, `Register.cpp`, `TextService.h/.cpp`, `EngineClient.h/.cpp`, `EditSession.h/.cpp`, `windows/tests/RegistrationTests.cpp`

**Interfaces:**
- Consumes: `composerKey`, `PipeClient`, `enginePipeName`.
- Produces: COM class `CLSID_Myanglish`, profile `GUID_MyanglishProfile` (fixed GUIDs in `Guids.h`), `DllRegisterServer`/`DllUnregisterServer` registering the in-proc server (`ThreadingModel=Apartment`), `ITfInputProcessorProfileMgr::RegisterProfile(CLSID, 0x0455, profile, L"Myanglish", …, substitute HKL 0x00000409)`, categories `GUID_TFCAT_TIP_KEYBOARD`, `GUID_TFCAT_TIPCAP_IMMERSIVESUPPORT`, `GUID_TFCAT_TIPCAP_SYSTRAYSUPPORT`, `GUID_TFCAT_TIPCAP_UIELEMENTENABLED`.
- `TextService` implements `ITfTextInputProcessorEx`, `ITfThreadMgrEventSink` (focus change → `end`), `ITfKeyEventSink`, `ITfCompositionSink`. `OnTestKeyDown` eats every mapped key while the helper is reachable; `OnKeyDown` sends `key` (with `before` read in an edit session when not composing), applies edits synchronously (`TF_ES_SYNC | TF_ES_READWRITE`), sets `*pfEaten = !keyToApp`. Before each key while composing, if the selection is not at the end of the typed range, send `end` and treat the key as fresh.
- `EngineClient::ask(const nlohmann::json&) -> std::optional<nlohmann::json>`: connects, starting `..\MyanglishEngine.exe` (relative to the DLL) if needed, 300 ms budget; `nullopt` → pass the key through.
- Typed range: `ITfRange` covering the typed letters (start gravity backward, end gravity forward). `replaceTyped` = `SetText` on it; `insert` = `ITfInsertAtSelection::InsertTextAtSelection`, extending the range; `replaceBeforeCaret` = selection clone shifted back `count`, `SetText`, becomes the typed range. If `InsertTextAtSelection` or `GetSelection` fails, use a TSF composition for this context (fallback mode, underlined).

- [ ] **Step 1: Failing tests** — `register adds the burmese profile` (regsvr32 x64 build in CI, enumerate via `ITfInputProcessorProfileMgr::GetProfile(TF_PROFILETYPE_INPUTPROCESSOR, 0x0455, CLSID, profile)`), `unregister removes it`.
- [ ] **Step 2–4:** implement; CI green (runner is admin).
- [ ] **Step 5:** Commit `feat(windows): TSF keyboard DLL`.

### Task 7: Suggestion row and end-to-end typing in CI

**Files:**
- Create: `windows/tip/CandidateWindow.h/.cpp`, `windows/common/Placement.h/.cpp`, `windows/tests/PlacementTests.cpp`, `windows/tests/e2e/TypingE2E.cpp`

**Interfaces:**
- Produces: `RECT placeRow(RECT wordRect, SIZE rowSize, RECT workArea, int gap)` (under the word's start, flipped above when it would leave the bottom, clamped left/right; same cases as `mac/Tests/MyanglishCoreTests/PanelPlacementTests.swift`); `CandidateWindow::show(const std::vector<std::wstring>&, int highlight, RECT wordRect)`, `hide()`, click → `TextService::pickFromWindow(int)` (async edit session). Font `Myanmar Text` for Burmese, `Segoe UI` for numbers; per-monitor DPI; light/dark from `AppsUseLightTheme`.
- E2E (CI, `continue-on-error` until it proves reliable): register DLL, add Burmese with the profile for the runner user, open Notepad, activate the profile (`ITfInputProcessorProfileMgr::ActivateProfile`), `SendInput` the cases, read text with UI Automation. Cases: `zay kya tl ` → `ဈေးကျတယ်`, `hello ` → `hello `, `zay` + Backspace×1 after Space → `zay`, `kyanor=` + Backspace → `kyanor`, `hello1` → `hello1`, `caret moved ends the word` (type `zay`, click before it, type `x`: no Burmese replacement), `no helper passes keys through` (helper exe renamed: typing `zay ` gives `zay `).

- [ ] **Steps:** placement tests first (fail → implement → pass); window; E2E; CI; commit `feat(windows): suggestion row and end-to-end test`.

### Task 8: Installer, release and docs

**Files:**
- Create: `windows/installer/Myanglish.iss`, `windows/installer/language.ps1`, `windows/TESTING.md`
- Modify: `.github/workflows/windows.yml` (installer + release upload), `README.md`, `site/index.html` (Windows install section), `docs/superpowers/specs/2026-11-30-myanglish-keyboard-design.md` (platforms)

**Interfaces:**
- Installer (admin): copies files listed in Global Constraints; `regsvr32 /s` both DLLs (x86 via `SysWOW64`); runs `language.ps1 -Add` as the original user: if Burmese (`my`) isn't in `Get-WinUserLanguageList`, adds it with only `0455:{CLSID}{profile}` and writes `HKCU\Software\Myanglish\AddedLanguage=1`; else adds the tip to the existing Burmese entry. Uninstall: unregister DLLs, `language.ps1 -Remove` removes the tip, and the language only if `AddedLanguage=1`; stops the helper first (`taskkill /im MyanglishEngine.exe`).
- Release: on `release: published`, after a `sign` step placeholder (no-op), `ISCC` builds `Myanglish-Setup.exe` and `gh release upload` attaches it.
- `TESTING.md`: the friend's checklist (install, SmartScreen "More info → Run anyway", Win + Space to Myanglish, the E2E cases by hand in Notepad, Word/WordPad, Chrome chat site, one desktop chat app, Caps Lock keeps a word, uninstall), with what to screenshot.

- [ ] **Steps:** write; CI builds the installer artifact; commit `feat(windows): installer, release and docs`.
