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
- 1–5 after a letter, click, ←→↑↓, Backspace, Alt+digit, swallowed keys, Tab/Esc/punctuation/shortcuts: unchanged.
- **Previous word hint:** the composer remembers the last word it finished (chosen or kept) and passes it to the engine as `convert(word, { previous })`. It survives Space; any other key that reaches the app, a cursor move, or focus loss forgets it.
  - Previous word Burmese → its word-pair (bigram) bonus applies to the new word's options.
  - Previous word English → the English-phrase rule counts it: a word that is valid in both languages, or a single letter, gets no suggestions, so `so`, `to`, `a` after an English word stay English.
- Multi-word dictionary entries no longer surface while typing (the engine still has them; phrase conversion still works for `convert` callers).

## Where it changes

- Engine: `convert(input, { previous } = {})`.
- Shared composer `test-page/src/composer.js`, Mac `Composer.swift` + `CandidateSource`, website demo (`site/src/demo-state.js`, `site/src/site.js`).
- Docs: README, mac/README, website keys table and hints, the main design spec, and the Windows design's key rules.
- Mac release 1.6.

## Builder's calls

- `previous` is the finished word's text, trimmed; classified with the same `wordKind` as any token.
- A word-by-word evaluation mode in `scripts/evaluate.mjs` (each case split on spaces, Space-picks with the previous hint, then compared) to measure the change against phrase mode.
- Punctuation after a typed word keeps the letters as today; making `.` choose the Burmese suggestion is a possible follow-up, not part of this change.
