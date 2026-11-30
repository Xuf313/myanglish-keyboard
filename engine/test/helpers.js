import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { parseTsv } from '../src/tsv.js';

const dataDirectory = fileURLToPath(new URL('../../data/', import.meta.url));

export function readData(relativePath) {
  return parseTsv(readFileSync(dataDirectory + relativePath, 'utf8'));
}

export function loadRuleData() {
  return { onsets: readData('rules/onsets.tsv'), rhymes: readData('rules/rhymes.tsv') };
}

export function loadBuiltData() {
  return JSON.parse(readFileSync(new URL('../../dist/data.json', import.meta.url), 'utf8'));
}
