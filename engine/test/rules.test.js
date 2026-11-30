import { test } from 'node:test';
import assert from 'node:assert/strict';
import { createRules } from '../src/rules.js';
import { loadRuleData } from './helpers.js';

const rules = createRules(loadRuleData());
const has = (token, expected) => rules.candidatesFor(token).some(candidate => candidate.burmese === expected);

test('kaung', () => assert.ok(has('kaung', 'ကောင်း')));
test('lar', () => assert.ok(has('lar', 'လား')));
test('ma', () => assert.ok(has('ma', 'မ')));
test('bite', () => assert.ok(has('bite', 'ဗိုက်')));
test('mingalar', () => assert.ok(has('mingalar', 'မင်္ဂလာ')));
test('par uses tall aa', () => assert.ok(has('par', 'ပါ')));
test('never empty for letters', () => assert.ok(rules.candidatesFor('xyzq').length > 0));
test('at most five', () => assert.ok(rules.candidatesFor('kaung').length <= 5));
test('sorted best first', () => {
  const scores = rules.candidatesFor('nay').map(candidate => candidate.score);
  assert.deepEqual(scores, [...scores].sort((first, second) => second - first));
});
