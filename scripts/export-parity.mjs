import { readFileSync, writeFileSync } from 'node:fs';
import { createEngine } from '../engine/src/index.js';
import { parseTsv } from '../engine/src/tsv.js';

const engine = createEngine(JSON.parse(readFileSync('dist/data.json', 'utf8')));
const sentenceInputs = ['data/test-set.tsv', 'data/holdout-set.tsv'].flatMap(path => parseTsv(readFileSync(path, 'utf8')).map(row => row[0]));
const extraInputs = ['', 'xyzq', '\\Htet ny kg lah', 'ok ny kg lah', '2 yauk'];
const parity = [...sentenceInputs, ...extraInputs].map(input => ({ input, candidates: engine.convert(input).map(candidate => candidate.text) }));
writeFileSync('dist/parity.json', JSON.stringify(parity));
console.log(`wrote dist/parity.json (${parity.length} inputs)`);
