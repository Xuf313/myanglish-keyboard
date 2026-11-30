# Myanglish Engine + Test Page Implementation Plan (Phase 1)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** An offline Myanglish→Burmese conversion engine (dictionary + sound rules + context ranking) and a test page that runs it with the real keyboard key flow, so the user can judge accuracy before the Mac keyboard is built.

**Architecture:** Plain JavaScript ES modules under `engine/src`, bundled by esbuild into one IIFE (`dist/myanglish-engine.js`, global `MyanglishEngine`) that runs in browsers and in JavaScriptCore. Data lives in TSV files compiled to `dist/data.json`. A pure `composer` state machine models the keyboard keys; the test page is a single HTML file with engine + data inlined, published as a private claude.ai artifact that stores user corrections in its database.

**Tech Stack:** Node 22, `node:test` + `node:assert/strict`, esbuild (dev dependency only), vanilla HTML/CSS/JS.

**Spec:** `docs/superpowers/specs/2026-11-30-myanglish-keyboard-design.md`

Phase 2 (Swift/InputMethodKit keyboard) gets its own plan after the user has tested this phase.

## Global Constraints

- Output is Burmese **Unicode** only, never Zawgyi.
- No network access and no paid service at runtime; the engine has zero runtime dependencies.
- The bundled engine must run in JavaScriptCore: no DOM, no Node APIs, no `fetch`, no top-level `await` in `engine/src`.
- `convert(input)` returns at most 5 candidates, best first.
- Burmese candidates always rank above the as-typed Latin text.
- Words inside one Burmese run are joined with no space; a space separates a Latin word from Burmese text.
- Third-party data only with a licence allowing free redistribution; record each source in `data/SOURCES.md`.
- Code style: no comments, meaningful variable names (no single-letter names).

## Review Focus

1. Case: `Ny Kg Lah` must give the same candidates as `ny kg lah` (tested in Task 1).
2. Messy spacing: leading/trailing/repeated spaces give the same result as single spaces (Task 1).
3. Unknown input (`xyzq`, `qq`): `convert` returns at least one Burmese candidate and never throws (Task 4).
4. Long input: 30 tokens convert in under 50 ms (Task 4).
5. Digits inside a phrase (`2 yauk`): digits pass through unchanged in candidates (Task 4).

---

### Task 1: Project scaffold, tokenizer, normaliser

**Files:**
- Create: `package.json`, `.gitignore`, `engine/src/tokenize.js`, `engine/src/normalize.js`
- Test: `engine/test/tokenize.test.js`, `engine/test/normalize.test.js`

**Interfaces:**
- Produces:
  - `tokenize(input: string) → Array<{ text: string, keepLatin: boolean, isDigits: boolean }>` — splits on whitespace; a leading `\` sets `keepLatin: true` and is stripped; `text` is lowercased unless `keepLatin`.
  - `normalizeToken(token: string) → string[]` — canonical keys for a lowercase token, most likely first, always including the token itself.

- [ ] **Step 1: Write failing tests**

```js
test('splits and lowercases', () => assert.deepEqual(tokenize('Ny Kg Lah').map(token => token.text), ['ny', 'kg', 'lah']));
test('messy spacing', () => assert.deepEqual(tokenize('  ny   kg lah ').map(token => token.text), ['ny', 'kg', 'lah']));
test('backslash keeps latin and case', () => assert.deepEqual(tokenize('\\Htet ny')[0], { text: 'Htet', keepLatin: true, isDigits: false }));
test('digits flagged', () => assert.equal(tokenize('2 yauk')[0].isDigits, true));
test('empty input', () => assert.deepEqual(tokenize('   '), []));
test('lah lar la share a key', () => assert.ok(normalizeToken('lah').some(key => normalizeToken('lar').includes(key))));
test('kg expands to kaung', () => assert.ok(normalizeToken('kg').includes('kaung')));
test('ll expands to lel', () => assert.ok(normalizeToken('ll').includes('lel')));
test('kyei and kyay share a key', () => assert.ok(normalizeToken('kyei').some(key => normalizeToken('kyay').includes(key))));
```

- [ ] **Step 2: Run `node --test engine/test` — expect FAIL (modules missing)**

- [ ] **Step 3: Implement.** `package.json`: `"type": "module"`, scripts `test: node --test engine/test test-page/test`, devDependency `esbuild`. `normalizeToken` applies an ordered table of shorthand expansions (`kg→kaung`, `ll→lel`, `dl→tal`, `tl→tal`, `ml→mal`, `br→bar`, `sr→sar`, `ny→nay`, `pr→par`, `lr→lar`…) and variant collapses (`ah/ar/a` endings → `ar`, `ei/ay` → `ay`, `ee/i`, `oo/u`, `el/ae/e` → `el`, doubled letters → single).

- [ ] **Step 4: Run `node --test engine/test` — expect PASS**

- [ ] **Step 5: Commit** — `git add -A && git commit -m "feat: tokenizer and normaliser"`

---

### Task 2: Sound rules (syllable → Burmese)

**Files:**
- Create: `engine/src/rules.js`, `data/rules/onsets.tsv`, `data/rules/rhymes.tsv`
- Test: `engine/test/rules.test.js`

**Interfaces:**
- Consumes: `normalizeToken` (Task 1)
- Produces: `createRules(ruleData: { onsets: Array<[latin, burmese, weight]>, rhymes: Array<[latin, burmese, weight]> }) → { candidatesFor(token: string) → Array<{ burmese: string, score: number }> }` — up to 5, best first. Rule data is loaded by the test from the TSV files via a helper `loadRuleData(dir)` in `engine/test/helpers.js` (Node-only).

Algorithm: split a normalised key into syllables by trying every onset (longest first, including medial clusters `ky gy ch sh hm hn hl hny th ht hs ph kh kw`) followed by every rhyme; a syllable = onset + rhyme, Burmese = onset glyph + rhyme glyphs; score = product of weights; keep the 5 best whole-token parses (beam). Vowel-initial syllables use onset `အ`.

Table decisions (extend as needed): onsets `k က`, `kh ခ`, `g ဂ`, `ng င`, `s စ`, `hs ဆ`/`s ဆ`, `z ဇ`, `ny ည`, `t တ`, `ht ထ`, `d ဒ`, `n န`, `p ပ`, `ph ဖ`, `b ဗ`/`b ဘ`, `m မ`, `y ယ`/`y ရ`, `r ရ`, `l လ`, `w ဝ`, `th သ`, `h ဟ`, `ky ကျ`, `gy ဂျ`, `ch ချ`, `sh ရှ`, `hm မှ`, `hn နှ`, `hl လှ`. Rhymes `ar ား`/`ar ာ`, `a` (inherent), `ay ေး`/`ay ေ`, `el ဲ`, `ee ီး`/`ee ီ`/`i ိ`, `oo ူး`/`u ု`, `o ို`/`oh ိုး`, `aw ော်`, `aung ောင်း`/`aung ောင်`, `ine ိုင်`, `ite ိုက်`, `ate ိတ်`, `an န်`/`an မ်`, `in င်`/`in ဉ်`, `al တ်`/`al ယ်`, `et က်`, `in င်း`, `one ုန်း`, `own ုံ`.

- [ ] **Step 1: Write failing tests**

```js
const has = (token, expected) => rules.candidatesFor(token).some(candidate => candidate.burmese === expected);
test('kaung', () => assert.ok(has('kaung', 'ကောင်း')));
test('lar', () => assert.ok(has('lar', 'လား')));
test('ma', () => assert.ok(has('ma', 'မ')));
test('bite', () => assert.ok(has('bite', 'ဗိုက်')));
test('mingalar', () => assert.ok(has('mingalar', 'မင်္ဂလာ')));
test('never empty for letters', () => assert.ok(rules.candidatesFor('xyzq').length > 0));
test('at most five', () => assert.ok(rules.candidatesFor('kaung').length <= 5));
```

(`mingalar` needs a kinzi rule: `n`/`ng` final followed by a `g`/`k` onset → `င်္`.)

- [ ] **Step 2: Run `node --test engine/test/rules.test.js` — expect FAIL**
- [ ] **Step 3: Implement `createRules` and the two TSV tables**
- [ ] **Step 4: Run — expect PASS**
- [ ] **Step 5: Commit** — `feat: syllable sound rules`

---

### Task 3: Lexicon, core dictionary, data build

**Files:**
- Create: `engine/src/lexicon.js`, `data/dictionary.tsv`, `data/bigrams.tsv`, `data/english.tsv`, `data/SOURCES.md`, `scripts/build-data.mjs`
- Test: `engine/test/lexicon.test.js`, `engine/test/data.test.js`

**Interfaces:**
- Consumes: `normalizeToken` (Task 1)
- Produces:
  - `dictionary.tsv` columns: `myanglish` (one or more space-separated tokens; `|` separates spelling variants) `\t burmese \t weight(1–1000)`.
  - `bigrams.tsv`: `previousBurmese \t burmese \t weight`.
  - `english.tsv`: `latin \t burmeseTransliteration` (ok→အိုကေ, phone→ဖုန်း, lol, bro, …).
  - `scripts/build-data.mjs` → writes `dist/data.json` = `{ dictionary, bigrams, english, rules: { onsets, rhymes } }`.
  - `createLexicon(data) → { lookup(tokens: string[]) → Array<{ burmese, weight }>, bigramWeight(previousBurmese, burmese) → number, englishFor(latin) → string | null }` — `lookup` matches on normalised keys of each token in the span.

- [ ] **Step 1: Write failing tests**

```js
test('multi-token phrase', () => assert.equal(lexicon.lookup(['ny', 'kg', 'lah'])[0].burmese, 'နေကောင်းလား'));
test('variant spelling', () => assert.equal(lexicon.lookup(['nay', 'kaung', 'lar'])[0].burmese, 'နေကောင်းလား'));
test('single word', () => assert.equal(lexicon.lookup(['bite'])[0].burmese, 'ဗိုက်'));
test('unknown', () => assert.deepEqual(lexicon.lookup(['xyzq']), []));
test('bigram context', () => assert.ok(lexicon.bigramWeight('ဗိုက်', 'ဆာ') > lexicon.bigramWeight('ဗိုက်', 'စာ')));
test('english', () => assert.equal(lexicon.englishFor('ok'), 'အိုကေ'));
test('every dictionary burmese is valid myanmar unicode', () => { for (const entry of data.dictionary) assert.match(entry.burmese, /^[က-႟\s]+$/); });
```

- [ ] **Step 2: Run — expect FAIL**
- [ ] **Step 3: Implement lexicon + build script; seed `dictionary.tsv` with ≥300 everyday chat entries** (greetings, pronouns, particles `tal/dl`, `lar/lah`, `lel/ll`, `bu`, `naw`, `par/pr`, common verbs/nouns, food, time, family, and every phrase used in the spec), `bigrams.tsv` with ≥100 pairs covering ambiguous tokens (`sar`, `pi`, `nay`), `english.tsv` with ≥50 words.
- [ ] **Step 4: Run `node scripts/build-data.mjs && node --test engine/test` — expect PASS**
- [ ] **Step 5: Commit** — `feat: lexicon and core dictionary`

---

### Task 4: Converter (ranking, Latin words, spacing) + evaluation

**Files:**
- Create: `engine/src/convert.js`, `engine/src/index.js`, `data/test-set.tsv`, `scripts/evaluate.mjs`
- Test: `engine/test/convert.test.js`

**Interfaces:**
- Consumes: `tokenize`, `createRules`, `createLexicon`
- Produces:
  - `createEngine(data) → { convert(input: string) → Array<{ text: string, score: number, source: 'dictionary' | 'rules' | 'mixed' }> }` exported from `engine/src/index.js`.
  - `test-set.tsv`: `input \t expectedBurmese`.
  - `scripts/evaluate.mjs` prints `top1: NN.N%  top5: NN.N%` and lists failures.

Algorithm: lattice over non-Latin tokens; each span of 1–4 tokens gets dictionary candidates (score from weight) and, for single tokens, rule candidates (score penalised below any dictionary match); beam search (width 20) left to right adding bigram weight between consecutive Burmese pieces; `keepLatin` tokens pass through as fixed Latin; digit tokens pass through unchanged; a token with no dictionary match is also tried split into dictionary-known pieces (`nykg` → `ny`+`kg`); tokens with an `englishFor` entry also produce a variant keeping the Latin word (source `mixed`). Join per Global Constraints spacing rule. Deduplicate by `text`, return top 5.

- [ ] **Step 1: Write failing tests**

```js
const top = input => engine.convert(input)[0].text;
const texts = input => engine.convert(input).map(candidate => candidate.text);
test('ny kg lah', () => assert.equal(top('ny kg lah'), 'နေကောင်းလား'));
test('case-insensitive', () => assert.deepEqual(texts('Ny Kg Lah'), texts('ny kg lah')));
test('bite sr dl', () => assert.equal(top('bite sr dl'), 'ဗိုက်ဆာတယ်'));
test('br srr ma ll', () => assert.equal(top('br srr ma ll'), 'ဘာစားမလဲ'));
test('mingalar par', () => assert.equal(top('mingalar par'), 'မင်္ဂလာပါ'));
test('kyay zu tin bar dl', () => assert.equal(top('kyay zu tin bar dl'), 'ကျေးဇူးတင်ပါတယ်'));
test('ma thi bu', () => assert.equal(top('ma thi bu'), 'မသိဘူး'));
test('unspaced shorthand', () => assert.equal(top('nykg lah'), 'နေကောင်းလား'));
test('bite alone', () => assert.equal(top('bite'), 'ဗိုက်'));
test('backslash word', () => assert.equal(top('\\Htet ny kg lah'), 'Htet နေကောင်းလား'));
test('mixed english offered', () => { const list = texts('ok ny kg lah'); assert.ok(list.includes('ok နေကောင်းလား')); assert.ok(list.includes('အိုကေနေကောင်းလား') || list.includes('အိုကေ နေကောင်းလား')); });
test('unknown never empty', () => assert.ok(engine.convert('xyzq').length > 0));
test('digits pass through', () => assert.ok(top('2 yauk').startsWith('2')));
test('empty', () => assert.deepEqual(engine.convert(''), []));
test('max five', () => assert.ok(engine.convert('nay').length <= 5));
test('30 tokens under 50ms', () => { const started = performance.now(); engine.convert(Array(30).fill('ny kg').join(' ')); assert.ok(performance.now() - started < 50); });
```

- [ ] **Step 2: Run — expect FAIL**
- [ ] **Step 3: Implement; seed `test-set.tsv` with ≥50 everyday sentences**
- [ ] **Step 4: Run `node --test engine/test` — PASS; run `node scripts/evaluate.mjs` and record the numbers in the commit message**
- [ ] **Step 5: Commit** — `feat: converter and evaluation (top1 X%, top5 Y%)`

---

### Task 5: Open data for coverage and frequencies

**Files:**
- Create: `scripts/import-open-data.mjs`, `data/open/` (generated, committed if licence allows), update `data/SOURCES.md`, `scripts/build-data.mjs`

**Interfaces:**
- Produces: additional dictionary/bigram rows merged by `build-data.mjs`, with core `dictionary.tsv` entries winning on conflict.

- [ ] **Step 1:** Find openly licensed Burmese word lists / romanization dictionaries and a Burmese text corpus reachable from this environment; record name, URL, licence in `SOURCES.md`. Reject anything without a redistribution-compatible licence. If nothing usable is reachable, record that in `SOURCES.md`, skip to Step 5.
- [ ] **Step 2:** Import script produces word frequencies and bigram counts in the existing TSV formats.
- [ ] **Step 3:** Run `node scripts/build-data.mjs && node --test engine/test` — PASS.
- [ ] **Step 4:** Run `node scripts/evaluate.mjs` — top-1 must not drop versus Task 4; if it does, lower open-data weights until it doesn't.
- [ ] **Step 5: Commit** — `feat: open data import (top1 X%, top5 Y%)`

---

### Task 6: Composer state machine (keyboard behaviour)

**Files:**
- Create: `test-page/src/composer.js`
- Test: `test-page/test/composer.test.js`

**Interfaces:**
- Consumes: `engine.convert`
- Produces: `createComposer(engine) → { handleKey(key: string) → { committed: string, composition: string, candidates: string[], highlight: number, passThrough: boolean } }`. `key` uses DOM `KeyboardEvent.key` names (`'a'`, `' '`, `'Enter'`, `'Tab'`, `'Escape'`, `'Backspace'`, `'ArrowDown'`, `'ArrowUp'`, `'1'`–`'5'`, `'.'`, `','`). `committed` is text to insert this keystroke; `passThrough: true` means the host should handle the key itself. This module is the reference behaviour for the Swift port in Phase 2.

- [ ] **Step 1: Write failing tests** (helper `typeAll(composer, 'bite sr dl')` sends each character)

```js
test('space stays in composition', () => { typeAll(composer, 'bite sr'); assert.equal(composer.handleKey('a').composition, 'bite sra'); });
test('enter commits top', () => { typeAll(composer, 'bite sr dl'); assert.equal(composer.handleKey('Enter').committed, 'ဗိုက်ဆာတယ်'); });
test('enter with empty composition passes through', () => assert.equal(composer.handleKey('Enter').passThrough, true));
test('number picks', () => { typeAll(composer, 'bite'); const state = composer.handleKey('2'); assert.equal(state.committed, engine.convert('bite')[1].text); });
test('tab commits as typed', () => { typeAll(composer, 'bite'); assert.equal(composer.handleKey('Tab').committed, 'bite'); });
test('period adds burmese full stop', () => { typeAll(composer, 'ny kg lah'); assert.equal(composer.handleKey('.').committed, 'နေကောင်းလား။'); });
test('comma adds burmese comma', () => { typeAll(composer, 'bite sr dl'); assert.equal(composer.handleKey(',').committed, 'ဗိုက်ဆာတယ်၊'); });
test('escape cancels', () => { typeAll(composer, 'bite'); const state = composer.handleKey('Escape'); assert.equal(state.composition, ''); assert.equal(state.committed, ''); });
test('backspace edits', () => { typeAll(composer, 'bite'); assert.equal(composer.handleKey('Backspace').composition, 'bit'); });
test('arrow moves highlight then enter commits it', () => { typeAll(composer, 'bite'); composer.handleKey('ArrowDown'); assert.equal(composer.handleKey('Enter').committed, engine.convert('bite')[1].text); });
test('space with empty composition passes through', () => assert.equal(composer.handleKey(' ').passThrough, true));
test('digit with empty composition passes through', () => assert.equal(composer.handleKey('3').passThrough, true));
```

- [ ] **Step 2: Run `node --test test-page/test` — FAIL**
- [ ] **Step 3: Implement**
- [ ] **Step 4: Run — PASS**
- [ ] **Step 5: Commit** — `feat: composer key handling`

---

### Task 7: Bundle, test page, publish

**Files:**
- Create: `scripts/bundle.mjs`, `scripts/build-page.mjs`, `test-page/index.template.html`, `test-page/src/page.js`
- Output: `dist/myanglish-engine.js`, `dist/test-page.html`

**Interfaces:**
- Consumes: `createEngine`, `createComposer`, `dist/data.json`, `data/test-set.tsv`
- Produces: `dist/myanglish-engine.js` exposing global `MyanglishEngine.createEngine(data)` (IIFE, no imports); `dist/test-page.html` with engine, composer, data and test set inlined.

Page contents: a text area where keystrokes go through the composer (inline underlined composition, numbered suggestion list under it, key hints: Enter / 1–5 / Tab / Esc); a "Wrong?" button per committed phrase that opens a field for the correct Burmese and saves `{ input, expected, gotTop, createdAt }` to the artifact database collection `corrections`; an "Accuracy" panel that runs the inlined test set and shows top-1/top-5. Load the `artifact-design` and `artifact-capabilities` skills before writing this page (the corrections store uses the `db` capability).

- [ ] **Step 1:** `node scripts/bundle.mjs` then verify JavaScriptCore compatibility headlessly: `node -e "const vm=require('vm');const context={};vm.runInNewContext(require('fs').readFileSync('dist/myanglish-engine.js','utf8'),context);const engine=context.MyanglishEngine.createEngine(require('./dist/data.json'));console.log(engine.convert('ny kg lah')[0].text)"` → prints `နေကောင်းလား`.
- [ ] **Step 2:** `node scripts/build-page.mjs`; open `dist/test-page.html` with Playwright, type `bite sr dl` + Enter, assert the text area contains `ဗိုက်ဆာတယ်`; type `bite` + Tab, assert `bite` was inserted; screenshot for self-check.
- [ ] **Step 3:** Publish `dist/test-page.html` as a private artifact with the `db` capability; confirm a test correction round-trips via `ArtifactData` list on `corrections`, then delete that test row.
- [ ] **Step 4: Commit** — `feat: test page`

---

### Task 8: Grow coverage to the accuracy target

**Files:**
- Modify: `data/dictionary.tsv`, `data/bigrams.tsv`, `data/english.tsv`, `data/test-set.tsv`, rule tables as needed

Target before handing to the user: `dictionary.tsv` ≥ 2,000 entries; `test-set.tsv` ≥ 150 sentences of everyday chat (written before tuning, not tuned against); evaluation **top-1 ≥ 85%, top-5 ≥ 95%**.

- [ ] **Step 1:** Expand `test-set.tsv` to ≥150 sentences first; run `node scripts/evaluate.mjs`; record baseline.
- [ ] **Step 2:** Expand dictionary/bigrams/rules driven by evaluation failures and by common chat vocabulary; rerun until targets met.
- [ ] **Step 3:** `node --test engine/test test-page/test` — PASS.
- [ ] **Step 4:** Rebuild + republish the artifact to the same URL.
- [ ] **Step 5: Commit** — `feat: expanded dictionary (top1 X%, top5 Y%)`

After Task 8 the user tests the page. Their saved corrections feed further rounds of Task 8 until they approve accuracy; then Phase 2 is planned.
