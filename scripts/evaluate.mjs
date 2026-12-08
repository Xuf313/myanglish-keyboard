import { readFileSync } from 'node:fs';
import { parseTsv } from '../engine/src/tsv.js';
import { createEngine } from '../engine/src/index.js';

const root = new URL('../', import.meta.url);
const engine = createEngine(JSON.parse(readFileSync(new URL('dist/data.json', root), 'utf8')));
const wordByWord = process.argv.includes('--words');
const casesPath = process.argv.slice(2).find(argument => !argument.startsWith('--')) ?? 'data/test-set.tsv';
const BURMESE_LETTER = /[\u1000-\u109F]/;

function typeWordByWord(input) {
  let text = '';
  let history = [];
  let previousBurmese = false;
  for (const word of input.split(/\s+/).filter(Boolean)) {
    const chosen = engine.convert(word, { history })[0]?.text ?? word;
    const burmese = BURMESE_LETTER.test(chosen);
    text += text === '' || (burmese && previousBurmese) ? chosen : ` ${chosen}`;
    history = [...history, { typed: word, chosen }].slice(-3);
    previousBurmese = burmese;
  }
  return text;
}
const cases = parseTsv(readFileSync(new URL(casesPath, root), 'utf8'));

let topOneHits = 0;
let topFiveHits = 0;
const failures = [];
for (const [input, expected] of cases) {
  const converted = wordByWord ? [typeWordByWord(input)] : engine.convert(input).map(candidate => candidate.text);
  const texts = converted.length > 0 ? converted : [input];
  if (texts[0] === expected) topOneHits++;
  if (texts.includes(expected)) topFiveHits++;
  if (texts[0] !== expected) failures.push(`${input}  expected ${expected}  got ${texts.join(' | ')}`);
}
const percent = hits => (100 * hits / cases.length).toFixed(1);
console.log(`cases: ${cases.length}  top1: ${percent(topOneHits)}%  top5: ${percent(topFiveHits)}%`);
for (const failure of failures) console.log(`  ✗ ${failure}`);
