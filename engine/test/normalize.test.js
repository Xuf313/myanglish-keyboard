import { test } from 'node:test';
import assert from 'node:assert/strict';
import { normalizeToken } from '../src/normalize.js';

test('lah lar la share a key', () => {
  assert.ok(normalizeToken('lah').some(key => normalizeToken('lar').includes(key)));
  assert.ok(normalizeToken('la').some(key => normalizeToken('lar').includes(key)));
});
test('kg expands to kaung', () => assert.ok(normalizeToken('kg').includes('kaung')));
test('ll expands to lel', () => assert.ok(normalizeToken('ll').includes('lel')));
test('kyei and kyay share a key', () => assert.ok(normalizeToken('kyei').some(key => normalizeToken('kyay').includes(key))));
test('includes the token itself first', () => assert.equal(normalizeToken('bite')[0], 'bite'));
test('hs spelling also matches s', () => assert.ok(normalizeToken('hsay').includes('say')));
test('ee is the i vowel before doubles collapse', () => assert.ok(normalizeToken('mee').includes('mi')));
