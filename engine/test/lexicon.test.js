import { test } from 'node:test';
import assert from 'node:assert/strict';
import { createLexicon } from '../src/lexicon.js';
import { loadBuiltData } from './helpers.js';

const lexicon = createLexicon(loadBuiltData());

test('multi-token phrase', () => assert.equal(lexicon.lookup(['ny', 'kg', 'lah'])[0].burmese, 'နေကောင်းလား'));
test('variant spelling', () => assert.equal(lexicon.lookup(['nay', 'kaung', 'lar'])[0].burmese, 'နေကောင်းလား'));
test('single word', () => assert.equal(lexicon.lookup(['bite'])[0].burmese, 'ဗိုက်'));
test('unknown', () => assert.deepEqual(lexicon.lookup(['xyzq']), []));
test('bigram context', () => assert.ok(lexicon.bigramWeight('ဗိုက်', 'ဆာ') > lexicon.bigramWeight('ဗိုက်', 'စာ')));
test('english', () => assert.equal(lexicon.englishFor('ok'), 'အိုကေ'));
test('not english', () => assert.equal(lexicon.englishFor('bite'), null));
test('exact spelling ranks first', () => assert.equal(lexicon.lookup(['ma'])[0].burmese, 'မ'));
