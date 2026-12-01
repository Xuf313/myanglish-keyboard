# Myanglish Mac Keyboard Implementation Plan (Phase 2)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A free, offline macOS input method (`Myanglish.app` in `~/Library/Input Methods`) that runs the phase 1 JS engine in JavaScriptCore and reproduces the composer.js typing flow in any app.

**Architecture:** A Swift package under `mac/` with a testable library `MyanglishCore` (JavaScriptCore engine bridge, Swift port of `composer.js`, key mapping, candidate panel placement) and an executable `Myanglish` (InputMethodKit server, input controller, candidate panel). `mac/build.sh` runs `npm run build`, `swift build -c release`, assembles the `.app` bundle with the engine JS + `data.json` as resources, and ad-hoc signs it. `mac/install.sh` copies it into `~/Library/Input Methods` and registers/enables/selects it through Text Input Sources.

**Tech Stack:** Swift 6.4 (Xcode 27.2 command-line tools, arm64, macOS 27.2), SwiftPM, Swift Testing, InputMethodKit, JavaScriptCore, AppKit, Carbon TIS APIs; Node for the existing engine build.

**Spec:** `docs/superpowers/specs/2026-11-30-myanglish-keyboard-design.md` (sections 4 and 5)

## Global Constraints

- No network access, no paid service, no Apple Developer account: ad-hoc signature `codesign --sign -`, installed by hand into `~/Library/Input Methods`.
- The app runs the bundled `dist/myanglish-engine.js` + `dist/data.json` unchanged — what was tested in phase 1 is what ships.
- Key behaviour is identical to `test-page/src/composer.js`; any behaviour change is made in composer.js (with a Node test) and in the Swift port together.
- Composition shows inline as underlined Latin marked text; candidates appear in a numbered window under the cursor, best first, at most 5.
- `.` → `။`, `,` → `၊`; Burmese candidates always rank above as-typed Latin (engine guarantee, untouched).
- Bundle id `org.myanglish.inputmethod.Myanglish`, display name `Myanglish`, deployment target macOS 13.
- Code style: no comments, meaningful variable names.

## Measured baseline (JavaScriptCore, this Mac)

Engine load 620 ms (once, at launch). Per-keystroke `convert`: 0.3 ms typical, 1.8 ms for a 24-char unspaced token, 9.3 ms for 30 tokens.

## Review Focus

1. Focus leaves mid-composition (click elsewhere, switch app, switch input source): the highlighted candidate is committed, marked text and the candidate window disappear (Task 3 `flush` test; Task 5 checklist).
2. Cmd/Ctrl shortcuts mid-composition (Cmd+A, Cmd+V, Ctrl+A): commit highlighted, then the app gets the shortcut (Task 1 + Task 3 tests).
3. Engine fails to load (missing/corrupt resource, JS exception): no crash, every key passes through so the user can still type (Task 2 init-throws test; Task 4 controller passes through when `engine == nil`).
4. Typing speed on long input: per-keystroke convert stays under 20 ms for a 24-char unspaced token and 30-token phrase (Task 2 timing test).
5. Candidate window at the bottom/right screen edge: flips above the cursor and stays on screen (Task 3 placement tests).

---

### Task 1: Composer behaviour for caret keys and shortcuts (JS reference)

**Files:**
- Modify: `test-page/src/composer.js`
- Test: `test-page/test/composer.test.js`

**Interfaces:**
- Produces: while composing, keys `ArrowLeft`, `ArrowRight`, `Home`, `End`, `Delete`, `PageUp`, `PageDown` return `state()` (swallowed, nothing changes); any other unhandled key — single character or named (`Shortcut`, `F5`, …) — returns `commit(selected(), true)`. Key name `Shortcut` means "Cmd or Ctrl held". With an empty composition every one of these passes through (unchanged).

- [ ] **Step 1: Write failing tests**

```js
for (const key of ['ArrowLeft', 'ArrowRight', 'Home', 'End', 'Delete', 'PageUp', 'PageDown']) {
  test(`${key} swallowed while composing`, () => { typeAll(composer, 'bite'); const state = composer.handleKey(key); assert.equal(state.composition, 'bite'); assert.equal(state.committed, ''); assert.equal(state.passThrough, false); });
}
test('shortcut commits highlighted then passes through', () => { typeAll(composer, 'bite sr dl'); const state = composer.handleKey('Shortcut'); assert.equal(state.committed, 'ဗိုက်ဆာတယ်'); assert.equal(state.passThrough, true); assert.equal(state.composition, ''); });
test('shortcut with empty composition passes through', () => assert.equal(composer.handleKey('Shortcut').passThrough, true));
test('arrow left with empty composition passes through', () => assert.equal(composer.handleKey('ArrowLeft').passThrough, true));
```

- [ ] **Step 2: Run `node --test test-page/test` — expect FAIL on the new tests**
- [ ] **Step 3: Implement in `composer.js`** — a `SWALLOWED_KEYS` array checked before the `switch`; the `default` branch ends with `return commit(selected(), true)`.
- [ ] **Step 4: Run `npm test` — expect all PASS**
- [ ] **Step 5: Commit** — `feat: composer swallows caret keys and commits before shortcuts`

---

### Task 2: Swift package and JavaScriptCore engine bridge

**Files:**
- Create: `mac/Package.swift`, `mac/.gitignore` (`.build/`, `build/`), `mac/Sources/MyanglishCore/MyanglishEngine.swift`, `scripts/export-parity.mjs`
- Modify: `package.json` (`build` script also runs `node scripts/export-parity.mjs`)
- Test: `mac/Tests/MyanglishCoreTests/MyanglishEngineTests.swift`

**Interfaces:**
- `Package.swift`: tools 6.0, `platforms: [.macOS(.v13)]`, `swiftLanguageModes: [.v5]`; targets `MyanglishCore` (library), `Myanglish` (executable, depends on core, `linkerSettings: [.linkedFramework("InputMethodKit")]`), `MyanglishCoreTests`.
- `scripts/export-parity.mjs` → `dist/parity.json`: `Array<{ input: string, candidates: string[] }>` for every input in `data/test-set.tsv` and `data/holdout-set.tsv` plus `''`, `'xyzq'`, `'\\Htet ny kg lah'`, `'ok ny kg lah'`, `'2 yauk'`, computed with the Node engine.
- Produces:
  - `public protocol CandidateSource: AnyObject { func candidates(for input: String) -> [String] }`
  - `public enum EngineError: Error { case loadFailed(String) }`
  - `public final class MyanglishEngine: CandidateSource { public init(scriptURL: URL, dataURL: URL) throws }` — reads both files, evaluates the script in a `JSContext`, sets the data string as a global and evaluates `MyanglishEngine.createEngine(JSON.parse(...))`; throws `loadFailed` on unreadable file, JS exception, or undefined engine. `candidates(for:)` invokes `convert` and maps `.text`; returns `[]` on JS exception.
- Tests locate the repo via `#filePath` → `../../../dist/`.

- [ ] **Step 1: Write failing tests**

```swift
@Test func topCandidate() throws { #expect(try loadEngine().candidates(for: "ny kg lah").first == "နေကောင်းလား") }
@Test func parityWithNode() throws {
    let engine = try loadEngine()
    for entry in try loadParity() { #expect(engine.candidates(for: entry.input) == entry.candidates, "\(entry.input)") }
}
@Test func missingResourceThrows() { #expect(throws: EngineError.self) { try MyanglishEngine(scriptURL: URL(fileURLWithPath: "/nonexistent.js"), dataURL: distURL("data.json")) } }
@Test func corruptDataThrows() throws { #expect(throws: EngineError.self) { try MyanglishEngine(scriptURL: distURL("myanglish-engine.js"), dataURL: distURL("myanglish-engine.js")) } }
@Test func keystrokeSpeed() throws {
    let engine = try loadEngine()
    for input in ["nykglahbitesrdlbrsrrmall", Array(repeating: "ny kg", count: 30).joined(separator: " ")] {
        for length in 1...input.count {
            let started = ContinuousClock.now
            _ = engine.candidates(for: String(input.prefix(length)))
            #expect(ContinuousClock.now - started < .milliseconds(20))
        }
    }
}
```

- [ ] **Step 2: Run `npm run build && swift test --package-path mac` — expect FAIL (types missing)**
- [ ] **Step 3: Implement `export-parity.mjs`, `Package.swift`, `MyanglishEngine.swift`; a placeholder `mac/Sources/Myanglish/main.swift` (`import AppKit`) so the package resolves**
- [ ] **Step 4: Run `npm run build && swift test --package-path mac` — expect PASS**
- [ ] **Step 5: Commit** — `feat(mac): JavaScriptCore engine bridge with Node parity`

---

### Task 3: Composer port, key mapping, panel placement

**Files:**
- Create: `mac/Sources/MyanglishCore/Composer.swift`, `mac/Sources/MyanglishCore/KeyMap.swift`, `mac/Sources/MyanglishCore/PanelPlacement.swift`
- Test: `mac/Tests/MyanglishCoreTests/ComposerTests.swift`, `KeyMapTests.swift`, `PanelPlacementTests.swift`

**Interfaces:**
- Consumes: `CandidateSource`, `MyanglishEngine` (Task 2)
- Produces:
  - `public struct ComposerState: Equatable { public let committed: String; public let composition: String; public let candidates: [String]; public let highlight: Int; public let passThrough: Bool }`
  - `public final class Composer { public init(source: CandidateSource); public var isComposing: Bool { get }; public func handleKey(_ key: String) -> ComposerState; public func flush() -> ComposerState }` — `handleKey` is a line-for-line port of `composer.js` after Task 1 (same key names, same `LITERAL_KEY` set `A–Z a–z 0–9 \ '`, same pick keys `1`–`5`). `flush()` commits the highlighted candidate (or the raw composition if there are none) with `passThrough: false`; with nothing composed it returns an empty state.
  - `public enum KeyMap { public static func composerKey(keyCode: UInt16, characters: String?, modifiers: NSEvent.ModifierFlags) -> String }` — `.command` or `.control` → `"Shortcut"`; key codes `36`,`76` → `Enter`, `48` `Tab`, `53` `Escape`, `51` `Backspace`, `117` `Delete`, `123` `ArrowLeft`, `124` `ArrowRight`, `125` `ArrowDown`, `126` `ArrowUp`, `115` `Home`, `119` `End`, `116` `PageUp`, `121` `PageDown`; otherwise `characters` if exactly one character, else `"Unidentified"`.
  - `public enum PanelPlacement { public static func origin(cursorRect: NSRect, panelSize: NSSize, screenFrame: NSRect) -> NSPoint }` — gap 4 pt; below the cursor (`y = cursorRect.minY - gap - height`), above (`y = cursorRect.maxY + gap`) when below would cross `screenFrame.minY`; `x = cursorRect.minX` clamped into `[screenFrame.minX, screenFrame.maxX - width]`.

- [ ] **Step 1: Write failing tests**

`ComposerTests.swift`: port every test in `test-page/test/composer.test.js` (including Task 1's) verbatim against the real engine, plus:

```swift
@Test func flushCommitsHighlighted() throws { let composer = try makeComposer(); typeAll(composer, "bite"); _ = composer.handleKey("ArrowDown"); let state = composer.flush(); #expect(state.committed == engine.candidates(for: "bite")[1]); #expect(state.composition == ""); #expect(!state.passThrough) }
@Test func flushWhenIdle() throws { #expect(try makeComposer().flush() == ComposerState(committed: "", composition: "", candidates: [], highlight: 0, passThrough: false)) }
@Test func pickBeyondCandidatesIgnored() throws {
    let source = FixedSource(["ဗိုက်", "ဘိုက်"])
    let composer = Composer(source: source)
    _ = composer.handleKey("b")
    let state = composer.handleKey("4")
    #expect(state.committed == ""); #expect(state.composition == "b"); #expect(!state.passThrough)
}
```

(`FixedSource` is a test-only `CandidateSource` returning a fixed list.)

`KeyMapTests.swift`:

```swift
@Test func commandIsShortcut() { #expect(KeyMap.composerKey(keyCode: 0, characters: "a", modifiers: .command) == "Shortcut") }
@Test func controlIsShortcut() { #expect(KeyMap.composerKey(keyCode: 0, characters: "a", modifiers: .control) == "Shortcut") }
@Test func returnAndKeypadEnter() { #expect(KeyMap.composerKey(keyCode: 36, characters: "\r", modifiers: []) == "Enter"); #expect(KeyMap.composerKey(keyCode: 76, characters: "\u{3}", modifiers: .numericPad) == "Enter") }
@Test func arrowsWithFunctionFlag() { #expect(KeyMap.composerKey(keyCode: 125, characters: "\u{F701}", modifiers: [.function, .numericPad]) == "ArrowDown") }
@Test func shiftLetter() { #expect(KeyMap.composerKey(keyCode: 4, characters: "H", modifiers: .shift) == "H") }
@Test func punctuation() { #expect(KeyMap.composerKey(keyCode: 47, characters: ".", modifiers: []) == ".") }
```

`PanelPlacementTests.swift` (screen `0,0,1440,900`, panel `200×120`):

```swift
@Test func belowCursor() { #expect(PanelPlacement.origin(cursorRect: NSRect(x: 100, y: 500, width: 1, height: 18), panelSize: NSSize(width: 200, height: 120), screenFrame: screen) == NSPoint(x: 100, y: 376)) }
@Test func flipsAboveAtBottom() { #expect(PanelPlacement.origin(cursorRect: NSRect(x: 100, y: 40, width: 1, height: 18), panelSize: size, screenFrame: screen) == NSPoint(x: 100, y: 62)) }
@Test func clampsRightEdge() { #expect(PanelPlacement.origin(cursorRect: NSRect(x: 1400, y: 500, width: 1, height: 18), panelSize: size, screenFrame: screen).x == 1240) }
```

- [ ] **Step 2: Run `swift test --package-path mac` — expect FAIL**
- [ ] **Step 3: Implement the three files**
- [ ] **Step 4: Run `swift test --package-path mac` — expect PASS**
- [ ] **Step 5: Commit** — `feat(mac): composer port, key mapping, panel placement`

---

### Task 4: Input method app, bundle, ad-hoc signing

**Files:**
- Create: `mac/Sources/Myanglish/main.swift`, `mac/Sources/Myanglish/InputController.swift`, `mac/Sources/Myanglish/CandidatePanel.swift`, `mac/Sources/Myanglish/EngineHolder.swift`, `mac/Resources/Info.plist`, `mac/tools/make-icon.swift`, `mac/build.sh`

**Interfaces:**
- Consumes: `MyanglishEngine`, `Composer`, `ComposerState`, `KeyMap`, `PanelPlacement`
- Produces:
  - `EngineHolder.shared: MyanglishEngine?` — created once in `main.swift` before `NSApplication.shared.run()` from `Bundle.main` resources `myanglish-engine.js` and `data.json`; `nil` (and `NSLog` the error) on failure.
  - `main.swift`: `IMKServer(name: "Myanglish_Connection", bundleIdentifier: Bundle.main.bundleIdentifier)` kept alive for the process lifetime.
  - `@objc(MyanglishInputController) final class InputController: IMKInputController` — one `Composer` per controller. `handle(_ event: NSEvent!, client sender: Any!) -> Bool`: only `.keyDown`; if `EngineHolder.shared == nil` return `false`; map with `KeyMap`, run `composer.handleKey`, then apply the state: insert `committed` with `insertText(_:replacementRange:)` when non-empty; set marked text (Latin composition, `.underlineStyle: NSUnderlineStyle.single`, caret at end) or clear it with an empty marked string when the composition became empty without a commit; show/refresh/hide the panel; return `!state.passThrough`. `commitComposition(_:)` and `deactivateServer(_:)` apply `composer.flush()` and hide the panel. Cursor rect from `client.attributes(forCharacterIndex: 0, lineHeightRectangle:)`.
  - `final class CandidatePanel` — one shared borderless, non-activating `NSPanel` at `.popUpMenu` level, `hidesOnDeactivate = false`; rows `"1  ဗိုက်"` … in the system font at 16 pt, the highlighted row on `NSColor.selectedContentBackgroundColor` with `alternateSelectedControlTextColor` text; `show(candidates: [String], highlight: Int, cursorRect: NSRect)` sizes to content, places via `PanelPlacement` on the screen containing the cursor; `hide()`.
  - `Info.plist`: `CFBundleIdentifier` `org.myanglish.inputmethod.Myanglish`, `CFBundleName`/`CFBundleDisplayName` `Myanglish`, `CFBundleExecutable` `Myanglish`, `CFBundlePackageType` `APPL`, `CFBundleShortVersionString` `1.0`, `CFBundleVersion` `1`, `LSMinimumSystemVersion` `13.0`, `LSBackgroundOnly` `true`, `NSPrincipalClass` `NSApplication`, `InputMethodConnectionName` `Myanglish_Connection`, `InputMethodServerControllerClass` `MyanglishInputController`, `tsInputMethodIconFileKey` `icon.tiff`, `TISIconIsTemplate` `true`, `tsInputMethodCharacterRepertoireKey` `[Mymr, Latn]`, `TISIntendedLanguage` `my`.
  - `make-icon.swift <out.tiff>`: draws `မ` black on transparent at 16×16 and 32×32 reps into one TIFF.
  - `build.sh` (bash, `set -euo pipefail`, run from anywhere): `npm run build` at repo root → `swift build -c release --package-path mac` → fresh `mac/build/Myanglish.app/Contents/{MacOS,Resources}` with the binary, `Info.plist`, `dist/myanglish-engine.js`, `dist/data.json`, `data/SOURCES.md` (CC BY-NC-SA attribution), generated `icon.tiff` → `codesign --force --sign - mac/build/Myanglish.app` → `codesign --verify --strict mac/build/Myanglish.app` → `plutil -lint`.

- [ ] **Step 1: Run `mac/build.sh` before the sources exist — expect FAIL**
- [ ] **Step 2: Implement all files above**
- [ ] **Step 3: Run `mac/build.sh` — expect exit 0, `codesign --verify` silent, `plutil` OK; `swift test --package-path mac` still PASS**
- [ ] **Step 4: Smoke-run headless: `mac/build/Myanglish.app/Contents/MacOS/Myanglish & sleep 3; kill %1` — expect no crash and no `NSLog` engine error in `log show --last 1m --predicate 'process == "Myanglish"'`**
- [ ] **Step 5: Commit** — `feat(mac): InputMethodKit app with candidate panel`

---

### Task 5: Install, enable, end-to-end test on this Mac

**Files:**
- Create: `mac/tools/input-source.swift`, `mac/install.sh`, `mac/uninstall.sh`, `mac/README.md`

**Interfaces:**
- `input-source.swift <register PATH | enable | select [SOURCE_ID] | disable | status | current>` — Carbon TIS: `TISRegisterInputSource(url)`; find by `kTISPropertyBundleID == org.myanglish.inputmethod.Myanglish` with `TISCreateInputSourceList(filter, true)`; `TISEnableInputSource` / `TISSelectInputSource` (Myanglish, or the source with `kTISPropertyInputSourceID == SOURCE_ID`) / `TISDisableInputSource`; `current` prints the selected keyboard source's ID; `status` prints `installed=<bool> enabled=<bool> selected=<bool>`; exit 1 when not found.
- `install.sh`: `mac/build.sh` → `killall Myanglish` (ignore failure) → replace `~/Library/Input Methods/Myanglish.app` → `register`, `enable`, `status`. If `status` reports not found, print: log out and back in, then System Settings → Keyboard → Input Sources → Edit → + → Burmese → Myanglish.
- `uninstall.sh`: `disable` → `killall Myanglish` → remove the app.
- `README.md`: build/install/uninstall commands, the key table from spec §4–5, and the CC BY-NC-SA 4.0 data notice.

- [ ] **Step 1: Implement the four files; run `mac/install.sh` — expect `installed=true enabled=true`**
- [ ] **Step 2: Record `swift mac/tools/input-source.swift current`, select Myanglish (`... select`), open TextEdit with computer-use, and run this checklist, screenshotting each result:**

| Type | Expected in document |
|---|---|
| `bite sr dl` Enter | `ဗိုက်ဆာတယ်`; underlined Latin + numbered window visible before Enter |
| `ny kg lah.` | `နေကောင်းလား။` |
| `bite sr dl,` | `ဗိုက်ဆာတယ်၊` |
| `bite` `2` | 2nd candidate shown in the window |
| `bite` ↓ Enter | 2nd candidate |
| `bite` Tab | `bite` |
| `bite` Esc | nothing inserted, window gone |
| `bitee` Backspace Enter | same as `bite` Enter |
| `bite` ← → Home End | composition and window unchanged |
| `ok ny kg lah` | window lists `ok နေကောင်းလား` |
| `\Htet ny kg lah` Enter | `Htet နေကောင်းလား` |
| Enter / Space / `3` with nothing composed | newline / space / `3` |
| `bite sr dl` Cmd+A | `ဗိုက်ဆာတယ်` inserted, then all text selected |
| `bite` then click elsewhere in the document | `ဗိုက်` committed, window gone |
| `bite` near the bottom of the window/screen | window above the cursor, fully visible |

  Repeat the first three rows in Notes. Fix any failure in the owning task's code with a new test, rebuild via `mac/install.sh`.
- [ ] **Step 3: Restore the recorded source with `select SOURCE_ID`, run `npm test && swift test --package-path mac` — expect PASS**
- [ ] **Step 4: Commit** — `feat(mac): install scripts and README`

After Task 5 the user types with the keyboard for real; issues they report feed new composer/engine tests and rebuilds.
