# Word-by-word typing Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Each typed word is handled on its own; Space chooses the highlighted Burmese suggestion (no space) or keeps English with its space; the previous word guides the ranking.

**Architecture:** The engine's `convert` takes an optional `{ previous }` hint (bigram seed + English-context rule). The shared JS composer, the Swift composer and the website demo switch to one-word compositions with the new Space/Enter rules and remember the last finished word.

**Tech Stack:** JS ES modules (`node:test`), Swift 6 toolchain / Swift Testing, JavaScriptCore.

**Spec:** `docs/superpowers/specs/2026-12-09-word-by-word-design.md`

## Global Constraints

- Comment-free code, meaningful names; offline; no new dependencies.
- Swift and JS composers stay rule-for-rule identical (same test names on both sides).
- `npm test` (Node) and `swift test` (in `mac/`) both green after each task that touches them; `npm run build` regenerates `dist/` (parity file included) before Swift tests.

## Review Focus

- `I`, `the`, `to` at the start of a sentence: no suggestions, Space types a space (pinned in Task 2).
- `go` / `me` after an English word: no suggestions (Task 1, Task 2).
- `\Htet` + Space: types `Htet ` without the backslash (Task 2).
- Space with nothing typed right after a chosen Burmese word types a real space and the next word still gets the Burmese hint (Task 2).
- Cursor move / focus loss mid-word forgets the previous word (Task 2 `flush`/`reset`).

---

### Task 1: Engine previous-word hint

**Files:**
- Modify: `engine/src/convert.js` (`convert`, `convertTokens`)
- Test: `engine/test/convert.test.js`

**Interfaces:**
- Produces: `convert(input: string, options?: { previous?: string }) -> Candidate[]`.
  - `previous` containing Burmese → used as the previous piece `{ text: previous, latin: false }` for `bigramBonus` of the first piece.
  - `previous` Latin → its last token is prepended for the English-phrase check only: return `[]` when `isEnglishPhrase(tokens) || isEnglishPhrase([previousToken, ...tokens])`.

- [ ] **Step 1: Failing tests**
```js
test('previous burmese word guides the next word', () => assert.equal(engine.convert('kya', { previous: 'ဈေး' })[0].text, 'ကျ'));
test('word valid in both languages after english stays english', () => assert.deepEqual(engine.convert('go', { previous: 'lets' }), []));
test('single letter after english stays english', () => assert.deepEqual(engine.convert('a', { previous: 'have' }), []));
test('myanglish word after english still converts', () => assert.equal(engine.convert('thwar', { previous: 'ok' })[0].text, 'သွား'));
test('no previous behaves as before', () => assert.deepEqual(texts('go'), engine.convert('go', {}).map(candidate => candidate.text)));
```
- [ ] **Step 2:** `node --test engine/test/convert.test.js` → the first three fail.
- [ ] **Step 3:** Implement as in Interfaces; `convertTokens(tokens, previousPiece = null)` uses `state.pieces.at(-1) ?? previousPiece`.
- [ ] **Step 4:** `npm test` → all pass.
- [ ] **Step 5:** Commit `feat(engine): previous-word hint`.

### Task 2: Word-by-word composer (JS reference + Swift port)

**Files:**
- Modify: `test-page/src/composer.js`, `test-page/test/composer.test.js`
- Modify: `mac/Sources/MyanglishCore/Composer.swift`, `mac/Sources/MyanglishCore/MyanglishEngine.swift`, `mac/Tests/MyanglishCoreTests/ComposerTests.swift`, `mac/Tests/MyanglishCoreTests/TestSupport.swift`

**Interfaces:**
- Consumes: Task 1 `convert(word, { previous })`.
- Produces (Swift): `protocol CandidateSource { func candidates(for input: String, previous: String) -> [String] }` plus extension `candidates(for:)` = `previous: ""`. `MyanglishEngine` passes `[input, ["previous": previous]]`.
- Composer state gains private `previousWord`. Public API unchanged.

Rules (both languages):
- Space while composing: candidates non-empty → `commit(candidates[highlight], passThrough: !burmese, chosen: burmese)`; empty → `keepTyped(passThrough: true)`. `previousWord` = committed text.
- Enter while composing: `keepTyped(passThrough: candidates.isEmpty)`.
- Space no longer appends to the composition.
- `previousWord` cleared by: any key at empty composition other than Space or a word-starting letter; any `keepTyped(passThrough: true)` from a key other than Space/Enter-without-passthrough; `flush()`; `reset()`.
- `refresh()` asks `candidates(for: composition, previous: previousWord)`.

- [ ] **Step 1: Failing tests** (JS names; Swift mirrors in camelCase). Replace phrase-era tests (`space stays in composition`, `digit after a digit is typed`, `digit while composing is typed`, `backslash word stays latin`, `suggestions stay while starting a new word`, phrase inputs like `bite sr dl` → single words) with:
```js
test('space chooses the highlighted burmese word without a space', () => { typeAll(composer, 'zay'); const state = composer.handleKey(' '); assert.equal(state.committed, 'ဈေး'); assert.equal(state.passThrough, false); });
test('space after an english word keeps it and types the space', () => { typeAll(composer, 'hello'); const state = composer.handleKey(' '); assert.equal(state.committed, 'hello'); assert.equal(state.passThrough, true); });
test('space chooses the arrowed suggestion', () => { typeAll(composer, 'zay'); composer.handleKey('ArrowRight'); assert.equal(composer.handleKey(' ').committed, engine.convert('zay')[1].text); });
test('previous burmese word guides the next', () => { typeAll(composer, 'zay '); assert.equal(typeAll(composer, 'kya').candidates[0], 'ကျ'); });
test('second space after a burmese word types a space', () => { typeAll(composer, 'zay '); assert.equal(composer.handleKey(' ').passThrough, true); });
test('hint survives a typed space', () => { typeAll(composer, 'zay  '); assert.equal(typeAll(composer, 'kya').candidates[0], 'ကျ'); });
test('english context keeps both-language words english', () => { typeAll(composer, 'lets '); assert.deepEqual(typeAll(composer, 'go').candidates, []); });
test('sentence-start english I has no suggestions', () => assert.deepEqual(typeAll(composer, 'I').candidates, []));
test('backslash word plus space types it without the backslash', () => { typeAll(composer, '\\Htet'); const state = composer.handleKey(' '); assert.equal(state.committed, 'Htet'); assert.equal(state.passThrough, true); });
test('enter keeps the letters of a myanglish word', () => { typeAll(composer, 'zay'); const state = composer.handleKey('Enter'); assert.equal(state.committed, 'zay'); assert.equal(state.passThrough, false); });
test('enter on english keeps it and acts as enter', () => { typeAll(composer, 'tomorrow'); const state = composer.handleKey('Enter'); assert.equal(state.committed, 'tomorrow'); assert.equal(state.passThrough, true); });
test('flush forgets the previous word', () => { typeAll(composer, 'lets '); composer.flush(); assert.ok(typeAll(composer, 'go').candidates.length > 0); });
test('punctuation forgets the previous word', () => { typeAll(composer, 'lets '); composer.handleKey('?'); assert.ok(typeAll(composer, 'go').candidates.length > 0); });
test('period after a space-chosen word is the burmese full stop', () => { typeAll(composer, 'zay '); assert.equal(composer.handleKey('.').committed, '။'); });
```
Keep every other existing test, rewritten to single words where it used a phrase (`ny kg lah` → `lah`, `bite sr dl` → `bite`).
- [ ] **Step 2:** `node --test test-page/test/composer.test.js` → new tests fail.
- [ ] **Step 3:** Implement the rules in `composer.js`; `npm test` passes.
- [ ] **Step 4:** Port to Swift (`CandidateSource`, `MyanglishEngine`, `Composer`, `FixedSource` gains the `previous` parameter); `npm run build && (cd mac && swift test)` passes.
- [ ] **Step 5:** Commit `feat: word-by-word typing, Space chooses`.

### Task 3: Website demo

**Files:**
- Modify: `site/src/demo-state.js`, `site/src/site.js`, `site/test/demo.test.js`

**Interfaces:**
- Produces: demo `space()` — input empty → insert `' '`; highlighted Burmese → pick; highlighted Latin → insert candidate + `' '`; no candidates → insert input + `' '`. `setInput` converts with `{ previous }`; `pick`/`keepTyped`/`space` set previous; `punctuate`/`clearOutput` clear it.
- `site.js`: an `input` event whose value ends in whitespace (desktop or phone keyboards) → `setInput(value.trim())` then `space()`; Enter → `keepTyped()`.

- [ ] **Step 1: Failing tests**: `space chooses burmese` (`zay` → output `ဈေး`), `space keeps english with a space` (`hello` → `hello `), `previous word guides the demo` (`zay`, space, `kya` → first candidate `ကျ`), `enter keeps the letters` (`zay` → `zay`). Replace phrase-input tests with single words.
- [ ] **Step 2:** `node --test site/test` → fail. **Step 3:** implement. **Step 4:** `npm test` passes; `npm run build`; open `dist/site/index.html` in the preview and type `zay kya tl hello` → `ဈေးကျတယ်hello `… (ends with English plus space).
- [ ] **Step 5:** Commit `feat(site): word-by-word demo`.

### Task 4: Evaluation word mode

**Files:** Modify `scripts/evaluate.mjs`

- [ ] **Step 1:** `--words` flag: split each case's input on spaces, convert word by word with `{ previous }` (top candidate, or the word itself when none), join Burmese pieces without space and Latin pieces with one, compare to expected top-1.
- [ ] **Step 2:** Run both modes on `data/test-set.tsv`, `data/holdout-set.tsv`, `data/coverage-set.tsv`, `data/english-set.tsv`; record numbers in the commit message. No threshold: this measures the change.
- [ ] **Step 3:** Commit `feat(eval): word-by-word mode`.

### Task 5: Docs, Windows design, release

**Files:** `README.md`, `mac/README.md`, `site/index.html` (hints line, keys table, "Spaces stay inside a phrase" line), `docs/superpowers/specs/2026-11-30-myanglish-keyboard-design.md` (typing rules), `docs/superpowers/specs/2026-12-09-myanglish-windows-design.md` (Typing section lines 60–67)

- [ ] **Step 1:** Replace Space/Enter rows: Space = choose highlighted Burmese (no space) / English keeps its space; Space again = a space; Enter = keep the letters. Remove "digits after a space" phrase example in favour of "digits with nothing typed".
- [ ] **Step 2:** `npm run build`, build the Mac app as in `mac/README.md`, install, user tests `zay kya tl`, `hello how are you`, `lets go`.
- [ ] **Step 3:** Commit `docs: word-by-word typing`; after the user confirms, merge to master, push, publish Mac 1.6.
