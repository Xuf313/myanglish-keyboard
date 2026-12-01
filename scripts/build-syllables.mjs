import { readFileSync, writeFileSync } from 'node:fs';
import { parseTsv } from '../engine/src/tsv.js';
import { rankSyllableSpellings } from './lib/syllables.mjs';

const [minimumWeight, maximumWeight] = (process.argv[2] ?? '30,300').split(',').map(Number);
const words = parseTsv(readFileSync('data/open/myg2p.dictionary.tsv', 'utf8'))
  .map(([variants, burmese]) => ({ spacedLatin: variants.split('|').find(variant => variant.includes(' ')), burmese }))
  .filter(row => row.spacedLatin);
const rows = rankSyllableSpellings(words, { minimumCount: 3, maximumPerKey: 3, minimumWeight, maximumWeight });
writeFileSync(
  'data/open/myg2p-syllables.dictionary.tsv',
  `# Syllable spellings counted from myG2P ver2.0 (Ye Kyaw Thu et al.) — CC BY-NC-SA 4.0 — https://github.com/ye-kyaw-thu/myG2P\n${rows.map(row => `${row.latin}\t${row.burmese}\t${row.weight}`).join('\n')}\n`
);
console.log(`wrote ${rows.length} syllable spellings from ${words.length} words`);
