# Word-by-word typing — design (short)

Approved 2026-12-09.

## Why

Typing a whole phrase before choosing is slow and the suggestion row changes under you. The user wants each word handled on its own, with Space doing the work: Burmese words join with no space, English words get their space as usual.

## Approaches

- **A. Space picks the highlighted suggestion (chosen).** Fastest; how Chinese and Japanese keyboards work. Replaces the earlier rule "text stays as typed unless you choose": Enter now keeps the letters.
- **B. Space keeps the typed letters, choose with Enter / 1–5.** Keeps the old rule but saves few keystrokes. Rejected by the user.

## Rules

- The typed word is one word: letters, `\`, `'` and Alt+digits. Space no longer extends it.
- **Space** while typing a word:
  - highlighted suggestion contains Burmese → choose it, no space typed;
  - no suggestions (English) or the highlighted one is Latin → keep the letters and type the space.
- **Space** with nothing being typed types a space, so a second Space after a Burmese word spaces words apart.
- **Enter** keeps the letters. With no suggestions it also reaches the app (new line / send); with suggestions it only keeps the letters.
- **Caps Lock** while typing a word keeps the letters and never reaches the app (added 2026-12-11 at the user's request). With nothing typed it changes nothing. Capitals don't affect Myanglish letters, and macOS's own Caps Lock switching (if turned on) still happens.
- 1–5 after a letter, click, ←→↑↓, Backspace, Alt+digit, swallowed keys, Tab/Esc/punctuation/shortcuts: unchanged.
- **Context:** the composer remembers the last three words it finished (what was typed and what was chosen) and passes them as `convert(word, { history: [{ typed, chosen }] })`. It survives Space; any other key that reaches the app, a cursor move, or focus loss forgets it.
  - Last word Burmese → its word-pair (bigram) bonus applies, and the engine also converts the last 1–3 typed words plus the new one as a phrase; when that phrase starts with what was already chosen, the rest is offered first (`a` → အ, then `yan` → ရမ်း; `thu ngal chin` → ချင်း).
  - Last word English → the English-phrase rule counts it: a word that is valid in both languages, or a single letter, gets no suggestions, so `so`, `to`, `a` after an English word stay English.
- **Backspace reopens** (added 2026-12-09 at the user's request): Backspace right after a finished word (a pick, or a kept word plus one space or punctuation mark) puts its typed letters back as the word being typed, with its suggestions and context; after a Burmese word followed by a space it deletes the space first. On the Mac it only reopens when the text before the cursor still matches.
- **Digits:** 1–5 after a letter choose only when that suggestion exists; otherwise the digit is typed into the word (`hello1`).
- **Auto space:** an English word finished with Space right after a chosen Burmese word also gets a space before it (`တယ် hello `).
- Measured (top-1, whole case typed with Space only): test-set 98.7% phrase → 84.5% word by word; holdout 92% → 76%; coverage 97.1% → 86.3%; english 100% → 93.3% (sentence-start `see`, `no`). Without the phrase context it was 63% / 52%. What's left is mostly the first word of a phrase (`kyay` → ကြေး before `zu` is typed), fixed by arrowing.
- Multi-word dictionary entries surface only through the context rule, never as one whole-phrase suggestion.

## Where it changes

- Engine: `convert(input, { history } = {})`.
- Shared composer `test-page/src/composer.js`, Mac `Composer.swift` + `CandidateSource`, website demo (`site/src/demo-state.js`, `site/src/site.js`).
- Docs: README, mac/README, website keys table and hints, the main design spec, and the Windows design's key rules.
- Mac release 1.6.

## Builder's calls

- A word-by-word evaluation mode in `scripts/evaluate.mjs` (each case split on spaces, Space-picks with the previous hint, then compared) to measure the change against phrase mode.
- Punctuation after a typed word keeps the letters as today; making `.` choose the Burmese suggestion is a possible follow-up, not part of this change.
