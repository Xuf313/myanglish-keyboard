import { test } from 'node:test';
import assert from 'node:assert/strict';
import { splitBurmeseSyllables, rankSyllableSpellings } from '../lib/syllables.mjs';

test('splits plain syllables', () => assert.deepEqual(splitBurmeseSyllables('ဆုံးဖြတ်'), ['ဆုံး', 'ဖြတ်']));
test('keeps dot below before asat in one syllable', () => assert.deepEqual(splitBurmeseSyllables('ကြည့်ရှု'), ['ကြည့်', 'ရှု']));
test('keeps kinzi stack together', () => assert.deepEqual(splitBurmeseSyllables('မင်္ဂလာ'), ['မင်္ဂ', 'လာ']));
test('independent vowel starts a syllable', () => assert.deepEqual(splitBurmeseSyllables('ဥပဒေ'), ['ဥ', 'ပ', 'ဒေ']));

test('ranks the most common spelling of a sound first', () => {
  const rows = rankSyllableSpellings([
    { spacedLatin: 'a sone', burmese: 'အဆုံး' },
    { spacedLatin: 'sone hpyat', burmese: 'ဆုံးဖြတ်' },
    { spacedLatin: 'sone', burmese: 'စုံ' }
  ], { minimumCount: 1, maximumPerKey: 3, minimumWeight: 30, maximumWeight: 300 });
  const sone = rows.filter(row => row.latin === 'sone');
  assert.equal(sone[0].burmese, 'ဆုံး');
  assert.ok(sone[0].weight > sone[1].weight);
});

test('skips words whose syllable counts do not line up', () => {
  const rows = rankSyllableSpellings([{ spacedLatin: 'a b c', burmese: 'အဆုံး' }], { minimumCount: 1, maximumPerKey: 3, minimumWeight: 30, maximumWeight: 300 });
  assert.deepEqual(rows, []);
});
