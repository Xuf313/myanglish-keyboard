import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import vm from 'node:vm';
import { createEngine } from '../../engine/src/index.js';
import { loadBuiltData } from '../../engine/test/helpers.js';
import { createSessions } from './session.js';

const engine = createEngine(loadBuiltData());

function client(sessions, session = 'one') {
  const ask = request => JSON.parse(sessions.request(JSON.stringify({ session, ...request })));
  const type = (text, before = '') => {
    let response;
    for (const key of text) response = ask({ op: 'key', key, before });
    return response;
  };
  return { ask, type };
}

test('typing zay space gives a replace edit', () => {
  const { type } = client(createSessions(engine));
  const response = type('zay ');
  assert.deepEqual(response.edits, [{ type: 'replaceTyped', text: 'ဈေး' }]);
  assert.equal(response.keyToApp, false);
  assert.equal(response.composition, '');
});

test('letters are inserted and suggestions come back', () => {
  const { type } = client(createSessions(engine));
  const response = type('zay');
  assert.deepEqual(response.edits, [{ type: 'insert', text: 'y' }]);
  assert.equal(response.candidates[0], 'ဈေး');
  assert.equal(response.highlight, 0);
});

test('two sessions keep separate words', () => {
  const sessions = createSessions(engine);
  const first = client(sessions, 'first');
  const second = client(sessions, 'second');
  first.type('za');
  second.type('hel');
  assert.equal(first.type('y').composition, 'zay');
  assert.equal(second.type('lo').composition, 'hello');
});

test('backspace reopens when before matches', () => {
  const { type, ask } = client(createSessions(engine));
  type('zay ');
  const response = ask({ op: 'key', key: 'Backspace', before: 'abc ဈေး' });
  assert.deepEqual(response.edits, [{ type: 'replaceBeforeCaret', count: 3, text: 'zay' }]);
  assert.equal(response.composition, 'zay');
  assert.equal(response.keyToApp, false);
});

test('backspace is normal when before does not match', () => {
  const { type, ask } = client(createSessions(engine));
  type('zay ');
  const response = ask({ op: 'key', key: 'Backspace', before: 'abc' });
  assert.deepEqual(response.edits, []);
  assert.equal(response.keyToApp, true);
});

test('english after burmese text gets a space', () => {
  const { type } = client(createSessions(engine));
  type('o', 'ကျွန်တော်');
  const response = type('k ');
  assert.deepEqual(response.edits, [{ type: 'replaceTyped', text: ' ok' }]);
  assert.equal(response.keyToApp, true);
});

test('pick by index', () => {
  const { type, ask } = client(createSessions(engine));
  type('zay');
  const response = ask({ op: 'pick', index: 1 });
  assert.deepEqual(response.edits, [{ type: 'replaceTyped', text: engine.convert('zay')[1].text }]);
});

test('end keeps text and forgets', () => {
  const { type, ask } = client(createSessions(engine));
  type('zay ');
  type('kya');
  const ended = ask({ op: 'end' });
  assert.deepEqual(ended.edits, []);
  assert.equal(ended.composition, '');
  assert.equal(ask({ op: 'key', key: 'Backspace', before: 'ဈေးkya' }).keyToApp, true);
});

test('close drops the session', () => {
  const { type, ask } = client(createSessions(engine));
  type('za');
  ask({ op: 'close' });
  assert.equal(type('y').composition, 'y');
});

test('bad json answers with keyToApp', () => {
  const response = JSON.parse(createSessions(engine).request('{not json'));
  assert.equal(response.keyToApp, true);
  assert.deepEqual(response.edits, []);
  assert.ok(response.error);
});

test('windows bundle runs in a plain script context', () => {
  const context = vm.createContext({});
  vm.runInContext(readFileSync(new URL('../../dist/myanglish-windows.js', import.meta.url), 'utf8'), context);
  context.dataText = readFileSync(new URL('../../dist/data.json', import.meta.url), 'utf8');
  vm.runInContext('MyanglishWindows.start(dataText, () => false)', context);
  const answers = ['z', 'a', 'y', ' '].map(key => JSON.parse(vm.runInContext(`MyanglishWindows.request(${JSON.stringify(JSON.stringify({ op: 'key', session: 's', key, before: '' }))})`, context)));
  assert.deepEqual(answers.at(-1).edits, [{ type: 'replaceTyped', text: 'ဈေး' }]);
  assert.deepEqual(JSON.parse(vm.runInContext('MyanglishWindows.convert("bite")', context))[0], 'ဗိုက်');
});

test('cleared text before the caret means no stale space', () => {
  const { type, ask } = client(createSessions(engine));
  type('tl ');
  ask({ op: 'key', key: 'h', before: '' });
  const response = type('ello ');
  assert.deepEqual(response.edits, []);
  assert.equal(response.keyToApp, true);
});
