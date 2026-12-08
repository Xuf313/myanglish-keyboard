# Data sources

- `data/dictionary.tsv`, `data/bigrams.tsv`, `data/english.tsv`, `data/rules/*.tsv`: written for this project (Claude, 2026-11-30).
- `data/open/myg2p.dictionary.tsv`: derived from **myG2P ver2.0** (Ye Kyaw Thu et al.), https://github.com/ye-kyaw-thu/myG2P — licence **CC BY-NC-SA 4.0**. Burmese words and their syllable pronunciations were converted to Myanglish spellings by `scripts/import-open-data.mjs`. Because of the NonCommercial term, this file must be removed if the keyboard is ever sold; the derived file stays under CC BY-NC-SA 4.0.
- No openly licensed Burmese chat corpus was reachable from the build environment, so bigrams are hand-written only.
- `data/open/myg2p-syllables.dictionary.tsv`: syllable spellings counted from the same myG2P data by `scripts/build-syllables.mjs` (how often each sounded syllable is written each way); CC BY-NC-SA 4.0 like its source.
- `data/coverage-set.tsv` (tuned against) and `data/coverage-holdout.tsv` (written before tuning; only general rules were changed after seeing it): everyday chat words for measuring coverage.
- `data/english-words.txt`: about 950 common English and chat words, written for this project; lines starting with `!` are always treated as English.
- `data/english-set.tsv`: English chat sentences that must stay as typed.
