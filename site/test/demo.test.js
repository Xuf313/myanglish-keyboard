import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { createEngine } from '../../engine/src/index.js';
import { loadBuiltData } from '../../engine/test/helpers.js';
import { createDemoState, pickIndexFor } from '../src/demo-state.js';

const engine = createEngine(loadBuiltData());

test('typing shows candidates best first', () => {
  const demo = createDemoState(engine);
  assert.equal(demo.setInput('ny kg lah').candidates[0], 'နေကောင်းလား');
});

test('enter inserts the highlighted candidate and clears the input', () => {
  const demo = createDemoState(engine);
  demo.setInput('bite sr dl');
  const view = demo.pick(demo.view().highlight);
  assert.equal(view.output, 'ဗိုက်ဆာတယ်');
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
  demo.setInput('ny kg lah');
  assert.equal(demo.punctuate('.').output, 'ny kg lah.');
});

test('period right after a chosen word is the burmese full stop', () => {
  const demo = createDemoState(engine);
  demo.setInput('ny kg lah');
  demo.pick(0);
  assert.equal(demo.punctuate('.').output, 'နေကောင်းလား။');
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
