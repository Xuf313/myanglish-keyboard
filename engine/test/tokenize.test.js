import { test } from 'node:test';
import assert from 'node:assert/strict';
import { tokenize } from '../src/tokenize.js';

test('splits and lowercases', () => assert.deepEqual(tokenize('Ny Kg Lah').map(token => token.text), ['ny', 'kg', 'lah']));
test('messy spacing', () => assert.deepEqual(tokenize('  ny   kg lah ').map(token => token.text), ['ny', 'kg', 'lah']));
test('backslash keeps latin and case', () => assert.deepEqual(tokenize('\\Htet ny')[0], { text: 'Htet', original: 'Htet', keepLatin: true, isDigits: false }));
test('digits flagged', () => assert.equal(tokenize('2 yauk')[0].isDigits, true));
test('empty input', () => assert.deepEqual(tokenize('   '), []));
