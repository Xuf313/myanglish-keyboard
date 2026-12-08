import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { createEngine } from '../../engine/src/index.js';
import { loadBuiltData } from '../../engine/test/helpers.js';
import { createDemoState, pickIndexFor } from '../src/demo-state.js';

const engine = createEngine(loadBuiltData());

test('typing shows candidates best first', () => {
  const demo = createDemoState(engine);
  assert.equal(demo.setInput('bite').candidates[0], 'ဗိုက်');
});

test('enter inserts the highlighted candidate and clears the input', () => {
  const demo = createDemoState(engine);
  demo.setInput('bite');
  const view = demo.pick(demo.view().highlight);
  assert.equal(view.output, 'ဗိုက်');
  assert.equal(view.input, '');
});

test('arrow moves the highlight within the list', () => {
  const demo = createDemoState(engine);
  demo.setInput('bite');
  assert.equal(demo.move(1).highlight, 1);
  assert.equal(demo.move(-5).highlight, 0);
});

test('period without choosing keeps the typing', () => {
  const demo = createDemoState(engine);
  demo.setInput('bite');
  assert.equal(demo.punctuate('.').output, 'bite.');
});

test('period right after a chosen word is the burmese full stop', () => {
  const demo = createDemoState(engine);
  demo.setInput('bite');
  demo.pick(0);
  assert.equal(demo.punctuate('.').output, 'ဗိုက်။');
});

test('period after a space stays a period', () => {
  const demo = createDemoState(engine);
  demo.setInput('bite');
  demo.pick(0);
  demo.typeLiteral(' ');
  assert.equal(demo.punctuate('.').output, 'ဗိုက် .');
});


test('escape keeps what was typed', () => {
  const demo = createDemoState(engine);
  demo.setInput('bite');
  assert.equal(demo.keepTyped().output, 'bite');
});

test('spaces typed between phrases go straight to the output', () => {
  const demo = createDemoState(engine);
  demo.setInput('bite');
  demo.pick(0);
  assert.equal(demo.typeLiteral(' ').output, 'ဗိုက် ');
});

test('digit right after a letter picks, otherwise it is typed', () => {
  assert.equal(pickIndexFor('2', 'bite'), 1);
  assert.equal(pickIndexFor('2', 'nga '), -1);
  assert.equal(pickIndexFor('7', 'bite'), -1);
  assert.equal(pickIndexFor('2', ''), -1);
  assert.equal(pickIndexFor('1', 'hello', 0), -1);
  assert.equal(pickIndexFor('3', 'bite', 2), -1);
});

test('page install command matches the readme', () => {
  const command = 'curl -fsSL https://github.com/Xuf313/myanglish-keyboard/releases/latest/download/install.sh | bash';
  assert.ok(readFileSync(new URL('../index.html', import.meta.url), 'utf8').includes(command));
  assert.ok(readFileSync(new URL('../../README.md', import.meta.url), 'utf8').includes(command));
});

test('english typing shows no suggestions', () => {
  const demo = createDemoState(engine);
  assert.deepEqual(demo.setInput('like testing').candidates, []);
});

test('space chooses the highlighted burmese word', () => {
  const demo = createDemoState(engine);
  demo.setInput('zay');
  assert.equal(demo.space().output, 'ဈေး');
});

test('space keeps english with a space', () => {
  const demo = createDemoState(engine);
  demo.setInput('hello');
  assert.equal(demo.space().output, 'hello ');
});

test('previous word guides the demo', () => {
  const demo = createDemoState(engine);
  demo.setInput('zay');
  demo.space();
  assert.equal(demo.setInput('kya').candidates[0], 'ကျ');
});

test('english context keeps both-language words english in the demo', () => {
  const demo = createDemoState(engine);
  demo.setInput('lets');
  demo.space();
  assert.deepEqual(demo.setInput('go').candidates, []);
});

test('enter keeps the letters', () => {
  const demo = createDemoState(engine);
  demo.setInput('zay');
  assert.equal(demo.keepTyped().output, 'zay');
});

test('space with nothing typed adds a space', () => {
  const demo = createDemoState(engine);
  demo.setInput('zay');
  demo.space();
  assert.equal(demo.space().output, 'ဈေး ');
});

test('english word right after a burmese word gets a space before it', () => {
  const demo = createDemoState(engine);
  demo.setInput('tl');
  demo.space();
  demo.setInput('hello');
  assert.equal(demo.space().output, 'တယ် hello ');
});

test('enter on english right after a burmese word adds the space before it', () => {
  const demo = createDemoState(engine);
  demo.setInput('akhu');
  demo.space();
  demo.setInput('typing');
  assert.equal(demo.keepTyped().output, 'အခု typing');
});

test('backspace right after space picks brings back the letters', () => {
  const demo = createDemoState(engine);
  demo.setInput('zay');
  demo.space();
  const view = demo.backspace();
  assert.equal(view.output, '');
  assert.equal(view.input, 'zay');
  assert.equal(view.candidates[0], 'ဈေး');
});

test('backspace after a burmese word and a space deletes the space first', () => {
  const demo = createDemoState(engine);
  demo.setInput('zay');
  demo.space();
  demo.space();
  assert.equal(demo.backspace().output, 'ဈေး');
  assert.equal(demo.backspace().input, 'zay');
});

test('backspace after an english word reopens it', () => {
  const demo = createDemoState(engine);
  demo.setInput('hello');
  demo.space();
  const view = demo.backspace();
  assert.equal(view.output, '');
  assert.equal(view.input, 'hello');
});

test('backspace with no finished word deletes a character', () => {
  const demo = createDemoState(engine);
  demo.typeLiteral('ab');
  assert.equal(demo.backspace().output, 'a');
});

test('deleting a new word to nothing lets backspace reopen the word before', () => {
  const demo = createDemoState(engine);
  demo.setInput('zay');
  demo.space();
  demo.editInput('k');
  demo.editInput('');
  assert.equal(demo.backspace().input, 'zay');
});

test('a reopened word deleted to nothing lets backspace reopen the word before it', () => {
  const demo = createDemoState(engine);
  demo.setInput('akhu');
  demo.space();
  demo.editInput('kyanor');
  demo.space();
  demo.backspace();
  demo.editInput('');
  assert.equal(demo.backspace().input, 'akhu');
});

test('english word typed right after burmese text gets a space before it', () => {
  const demo = createDemoState(engine);
  demo.setInput('zay');
  demo.space();
  demo.editInput('k');
  demo.editInput('');
  demo.backspace();
  demo.editInput('');
  demo.typeLiteral('ဈေး');
  demo.editInput('typing');
  assert.equal(demo.space().output, 'ဈေး typing ');
});
