import { test } from 'node:test';
import assert from 'node:assert/strict';
import { loadBuiltData } from './helpers.js';

const data = loadBuiltData();

test('every dictionary burmese is valid myanmar unicode', () => {
  for (const entry of data.dictionary) assert.match(entry.burmese, /^[က-႟]+$/, entry.variants.join('|'));
});
test('dictionary has at least 300 entries', () => assert.ok(data.dictionary.length >= 300, String(data.dictionary.length)));
test('bigrams have at least 100 pairs', () => assert.ok(data.bigrams.length >= 100, String(data.bigrams.length)));
test('english has at least 50 words', () => assert.ok(data.english.length >= 50, String(data.english.length)));
test('weights are 1 to 1000', () => {
  for (const entry of data.dictionary) assert.ok(entry.weight >= 1 && entry.weight <= 1000, entry.variants.join('|'));
});
