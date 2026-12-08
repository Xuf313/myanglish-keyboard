# Myanglish Keyboard for macOS — Design

Date: 2026-11-30

## Intent

A macOS keyboard (input method) that lets the user type Myanglish — Burmese written in Latin letters, the way people text ("ny kg lah", "bite sr dl, br srr ma ll") — in any app and get correct Burmese Unicode (နေကောင်းလား, ဗိုက်ဆာတယ်, ဘာစားမလဲ).

The user wants accuracy as close as possible to Claude's own reading of Myanglish, and the product must be **completely free**: no API keys, no paid services, no internet required at runtime.

The user wants to **test the conversion before the Mac keyboard is built**.

## Goals

- Convert everyday chat Myanglish, including shorthand (kg, ll, dl, tl, ml…) and inconsistent spelling (kyay/kyei, lar/lah), to Burmese Unicode.
- Show a suggestion list of 2–5 options; the user picks with number keys when the top guess is wrong.
- Run fully offline on the Mac, instantly (no perceptible delay while typing).
- A test page using the exact same engine, so what is tested is what ships.

## Non-goals

- Zawgyi output (Unicode only).
- Translation (Myanglish → English or Burmese → English). This is transliteration/conversion into Burmese script only.
- iOS, Windows, Android.
- A trained neural model (Approach C) in v1. It is a possible later upgrade (see Approaches).

## Anti-goals

- Anything that costs the user money to run, or needs an account/API key.
- Typing lag.
- Sending what the user types anywhere (the keyboard must not use the network).

## Constraints

- macOS input methods are built in Swift/Objective-C with Apple's InputMethodKit.
- No paid Apple Developer account: the keyboard will be unsigned/ad-hoc signed and installed manually into `~/Library/Input Methods`.
- The build environment for this session is Linux; the macOS app needs a Mac (Xcode) or a macOS CI runner to compile.
- Any third-party word lists / text used for data must have a licence that allows free redistribution inside the app.

## Approaches considered

**A. Dictionary only.** Look up each typed word/phrase in a Myanglish→Burmese list with spelling variants; rank by frequency and previous word. Simple and very accurate on known words, but returns nothing for unknown words.

**B. Dictionary + sound rules (CHOSEN).** As A, plus a syllable-level phonetic converter that builds Burmese spellings from romanized sounds when a word is not in the dictionary ("min"+"ga"+"lar" → မင်္ဂလာ). Always produces candidates; rule-built guesses are less certain but surface in the suggestion list.

**C. Small on-device trained model.** Best handling of context in principle, but needs hundreds of thousands of training pairs that would have to be synthesised from Burmese text via B's own rules, needs GPU training and experimentation, and may underperform B if the synthetic data doesn't match real typing habits.

**Decision:** The user chose B. C is recognised as a possible future upgrade built on top of B (B's rules generate C's training data; the user's test corrections become C's evaluation set). C is adopted only if it beats B on the user's own test sentences.

## Decided parts of the how

### 1. Conversion engine (JavaScript, shared)

Written once in plain JavaScript with no dependencies, so the same code runs in the test page (browser) and inside the Mac keyboard (via JavaScriptCore, built into macOS).

Pipeline for an input phrase (the text currently being composed):

1. **Tokenise** on spaces and on boundaries the user didn't space (e.g. "nykglah" should still work where possible).
2. **Normalise** each token into a canonical form (lowercase, collapse spelling variants: `lah/lar/la`, `kg/kaung`, `ll/lel/lae`, doubled vowels, `ay/ei`, etc.).
3. **Candidate generation per span** (a span is one or more consecutive tokens):
   - Dictionary lookup — single words and multi-token phrases ("ny kg lah" → နေကောင်းလား as one entry).
   - Sound-rule fallback — syllable parser mapping onsets/medials/rhymes/tones to Burmese characters, producing several plausible spellings ranked by rule confidence.
4. **Ranking** — choose the best segmentation/combination with a lattice search (Viterbi/beam) scoring: dictionary vs rule origin, word frequency, and word-pair (bigram) likelihood for context (e.g. "sr" after "bite" → ဆာ hungry; "sr" after "ma"/"pi" → စား eat).
5. **Output** — top 5 full-phrase candidates, best first.

The engine API is small: `convert(input) → [{burmese, score, source}]`.

### 2. Data

- **Core dictionary, written by Claude in-session**: common chat words, phrases, particles and shorthand with their variants. Format: a simple text/JSON file of `myanglish variants → Burmese`, plus a frequency weight.
- **Open Burmese resources** (licence-permitting) to extend coverage and provide word frequencies and bigrams — e.g. Burmese word lists / romanization dictionaries and Burmese Wikipedia text for frequency counts.
- **Sound-rule tables**: onset consonants, medials (ya-pin, ya-yit, wa-hswe, ha-hto), vowels/finals, tone marks, kinzi/stacked consonants for common loan patterns.
- All data is compiled into one file the engine loads at start-up.

### 3. Test page (phase 1 — what the user tests)

A web page (published as a private claude.ai artifact so it opens in any browser) running the real engine:

- A text box: type Myanglish, see the live suggestion list beneath, pick with number keys — mimicking the keyboard.
- A "this is wrong" action: the user types the correct Burmese (or picks the right candidate) and the correction is saved.
- Corrections are stored in the artifact's shared database so Claude can read them back and improve the dictionary/rules between rounds.
- A small built-in test set of sentences with expected output, showing an accuracy percentage, so improvements are measurable.

### 4. Mac keyboard (phase 2 — only after the user is happy with phase 1)

- Swift app using InputMethodKit, registered as an input source the user adds in System Settings → Keyboard → Input Sources.
- Runs the JavaScript engine + data via JavaScriptCore; no network access.
- Typing flow:
  - Latin letters are typed straight into the app as plain text, with no underline (changed 2026-12-09 at the user's request); choosing a suggestion replaces the typed letters with the Burmese. Apps that can't report the cursor position fall back to underlined composing (marked text).
  - Suggestion window appears under the cursor with numbered candidates, updated on every keystroke.
  - Word by word (changed 2026-12-09 at the user's request, see `2026-12-09-word-by-word-design.md`): Space finishes the word. It chooses the highlighted Burmese suggestion with no space, or keeps an English word and types the space (adding one before it right after a chosen Burmese word). Enter keeps the letters. 1–5 right after a letter or a click choose. The last three finished words guide the next word's suggestions.
  - 1–5 typed right after a letter insert that suggestion; digits with nothing typed are typed (`nga 5 yauk`); Option+digit always types the digit (`m2`); arrow keys move the highlight (changed 2026-12-01 after user testing).
  - Anything else that ends the phrase (punctuation, Tab, Esc, shortcuts, clicking away) keeps what was typed in Latin letters; those keys then reach the app as usual (Esc has no Myanglish role, changed 2026-12-09 at the user's request). `.` and `,` typed right after a chosen word become ။ and ၊.
  - Space pressed when nothing is being composed inserts a normal space.
  - Backspace edits the composition. ← → (and ↑ ↓) move the highlight. The suggestion window is one compact horizontal row, and the typed text is shown without an underline.
  - Caps Lock is left to macOS's own "switch to and from ABC" option; Myanglish does not watch it and asks for no Input Monitoring permission. If macOS leaves Myanglish out of that switch, the user switches from the menu bar (user's choice, 2026-12-01, replacing the earlier Input Monitoring watcher).
  - Digits typed when nothing is being composed pass through as ASCII digits (builder's call).

### 5. Keeping words in Latin letters

- Whole composition: Tab (above).
- One word inside a phrase: prefix it with `\` (`\Htet ny kg lah` → Htet နေကောင်းလား).
- Known English/slang words (ok, lol, bro, phone…) automatically also get mixed-script candidates (`ok ny kg lah` → "ok နေကောင်းလား" and "အိုကေ နေကောင်းလား").
- Common English words and phrases stay English (changed 2026-12-09 at the user's request): a word in the common-English list with no Myanglish reading stays as typed, and a phrase with no Myanglish-only word and at least one English-only word shows no suggestions at all, so it stays as typed (single letters count as neither). Words that are both (bite, pay, par) are still converted.

The test page (phase 1) mimics all of the above keys so the user tests the real flow.
- Installed by copying the built `.app` into `~/Library/Input Methods`, then enabling it.

## Left to the builder

- Exact normalisation rules and variant tables.
- The scoring formula and weights in ranking.
- Which open datasets to use, after checking licences.
- Dictionary file format.
- Visual styling of the test page and suggestion window.
- Test set contents (seeded from the examples in this conversation and common chat phrases).
- How the Mac app is compiled (macOS CI runner vs the user's Mac) — decided when phase 2 starts.
