import { test } from 'node:test';
import assert from 'node:assert/strict';
import { planEdits, keyGoesToApp } from '../src/planner.js';

const state = (fields = {}) => ({ committed: '', composition: '', candidates: [], highlight: 0, passThrough: false, reopened: '', ...fields });

test('letter starts by inserting', () => assert.deepEqual(planEdits('', 'z', state({ composition: 'z' })), [{ type: 'insert', text: 'z' }]));
test('next letter inserts only itself', () => assert.deepEqual(planEdits('za', 'y', state({ composition: 'zay' })), [{ type: 'insert', text: 'y' }]));
test('space pick replaces the typed word', () => assert.deepEqual(planEdits('zay', ' ', state({ committed: 'ဈေး' })), [{ type: 'replaceTyped', text: 'ဈေး' }]));
test('english space keeps text and lets the key through', () => {
  const englishSpace = state({ committed: 'hello', passThrough: true });
  const edits = planEdits('hello', ' ', englishSpace);
  assert.deepEqual(edits, []);
  assert.equal(keyGoesToApp(edits, englishSpace), true);
});
test('backspace rewrites the typed word', () => assert.deepEqual(planEdits('zay', 'Backspace', state({ composition: 'za' })), [{ type: 'replaceTyped', text: 'za' }]));
test('backspace on last letter clears it', () => assert.deepEqual(planEdits('z', 'Backspace', state()), [{ type: 'replaceTyped', text: '' }]));
test('backspace is eaten while typing', () => assert.equal(keyGoesToApp([{ type: 'replaceTyped', text: 'za' }], state({ composition: 'za' })), false));
test('reopen replaces before the caret', () => assert.deepEqual(planEdits('', 'Backspace', state({ composition: 'zay', reopened: 'ဈေး' })), [{ type: 'replaceBeforeCaret', count: 3, text: 'zay' }]));
test('reopen after a kept word replaces the word and its mark', () => assert.deepEqual(planEdits('', 'Backspace', state({ composition: 'kyanor', reopened: 'kyanor=' })), [{ type: 'replaceBeforeCaret', count: 7, text: 'kyanor' }]));
test('auto space english after burmese', () => assert.deepEqual(planEdits('ok', ' ', state({ committed: ' ok', passThrough: true })), [{ type: 'replaceTyped', text: ' ok' }]));
test('burmese mark with nothing typed inserts it', () => assert.deepEqual(planEdits('', '.', state({ committed: '။' })), [{ type: 'insert', text: '။' }]));
test('keeping the letters changes nothing', () => assert.deepEqual(planEdits('zay', 'Enter', state({ committed: 'zay' })), []));
test('nothing typed and nothing committed changes nothing', () => assert.deepEqual(planEdits('', 'Enter', state({ passThrough: true })), []));
test('backspace with nothing typed and nothing reopened changes nothing', () => assert.deepEqual(planEdits('', 'Backspace', state({ passThrough: true })), []));
