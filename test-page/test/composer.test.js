import { test, beforeEach } from 'node:test';
import assert from 'node:assert/strict';
import { createEngine } from '../../engine/src/index.js';
import { createComposer } from '../src/composer.js';
import { loadBuiltData } from '../../engine/test/helpers.js';

const engine = createEngine(loadBuiltData());
let composer;
beforeEach(() => { composer = createComposer(engine); });
const typeAll = (target, text) => { let state; for (const character of text) state = target.handleKey(character); return state; };

test('space stays in composition', () => { typeAll(composer, 'bite sr'); assert.equal(composer.handleKey('a').composition, 'bite sra'); });
test('candidates update while typing', () => assert.equal(typeAll(composer, 'bite sr dl').candidates[0], 'ဗိုက်ဆာတယ်'));
test('enter commits top', () => { typeAll(composer, 'bite sr dl'); assert.equal(composer.handleKey('Enter').committed, 'ဗိုက်ဆာတယ်'); });
test('composition clears after commit', () => { typeAll(composer, 'bite'); assert.equal(composer.handleKey('Enter').composition, ''); });
test('enter with empty composition passes through', () => assert.equal(composer.handleKey('Enter').passThrough, true));
test('digit right after a letter picks', () => { typeAll(composer, 'bite'); assert.equal(composer.handleKey('2').committed, engine.convert('bite')[1].text); });
test('digit after a digit is typed', () => { typeAll(composer, 'nga 5'); assert.equal(composer.handleKey('2').composition, 'nga 52'); });
test('digit six after a letter is typed', () => { typeAll(composer, 'bite'); assert.equal(composer.handleKey('7').composition, 'bite7'); });
test('option digit after a letter is typed', () => { typeAll(composer, 'm'); const state = composer.handleKey('Alt+2'); assert.equal(state.composition, 'm2'); assert.equal(state.committed, ''); });
test('digit while composing is typed', () => { typeAll(composer, 'nga '); const state = composer.handleKey('5'); assert.equal(state.composition, 'nga 5'); assert.equal(state.committed, ''); });
test('option digit with empty composition inserts the digit', () => { const state = composer.handleKey('Alt+1'); assert.equal(state.committed, '1'); assert.equal(state.passThrough, false); });
test('tab with empty composition passes through', () => assert.equal(composer.handleKey('Tab').passThrough, true));
test('backspace edits', () => { typeAll(composer, 'bite'); assert.equal(composer.handleKey('Backspace').composition, 'bit'); });
test('backspace with empty composition passes through', () => assert.equal(composer.handleKey('Backspace').passThrough, true));
test('arrow moves highlight then enter commits it', () => { typeAll(composer, 'bite'); composer.handleKey('ArrowDown'); assert.equal(composer.handleKey('Enter').committed, engine.convert('bite')[1].text); });
test('arrow up stops at first', () => { typeAll(composer, 'bite'); assert.equal(composer.handleKey('ArrowUp').highlight, 0); });
test('space with empty composition passes through', () => assert.equal(composer.handleKey(' ').passThrough, true));
test('digit with empty composition passes through', () => assert.equal(composer.handleKey('3').passThrough, true));
test('backslash word stays latin', () => { typeAll(composer, '\\Htet ny kg lah'); assert.equal(composer.handleKey('Enter').committed, 'Htet နေကောင်းလား'); });
test('suggestions stay while starting a new word', () => assert.ok(typeAll(composer, 'ny k').candidates.length > 0));
for (const key of ['Home', 'End', 'Delete', 'PageUp', 'PageDown']) {
  test(`${key} swallowed while composing`, () => { typeAll(composer, 'bite'); const state = composer.handleKey(key); assert.equal(state.composition, 'bite'); assert.equal(state.committed, ''); assert.equal(state.passThrough, false); });
}
test('shortcut with empty composition passes through', () => assert.equal(composer.handleKey('Shortcut').passThrough, true));
test('arrow left with empty composition passes through', () => assert.equal(composer.handleKey('ArrowLeft').passThrough, true));
for (const key of ['Shift', 'CapsLock', 'Dead', 'Process', 'Unidentified']) {
  test(`${key} keeps composition`, () => { typeAll(composer, '\\'); const state = composer.handleKey(key); assert.equal(state.composition, '\\'); assert.equal(state.committed, ''); });
}
test('tab leaves typing as typed and passes through', () => { typeAll(composer, 'bite'); const state = composer.handleKey('Tab'); assert.equal(state.committed, 'bite'); assert.equal(state.passThrough, true); });
test('escape keeps typing and goes to the app', () => { typeAll(composer, 'bite'); const state = composer.handleKey('Escape'); assert.equal(state.committed, 'bite'); assert.equal(state.composition, ''); assert.equal(state.passThrough, true); });
test('period without choosing keeps typing then passes through', () => { typeAll(composer, 'ny kg lah'); const state = composer.handleKey('.'); assert.equal(state.committed, 'ny kg lah'); assert.equal(state.passThrough, true); });
test('other punctuation keeps typing then passes through', () => { typeAll(composer, 'ny kg lah'); const state = composer.handleKey('?'); assert.equal(state.committed, 'ny kg lah'); assert.equal(state.passThrough, true); });
test('shortcut keeps typing then passes through', () => { typeAll(composer, 'bite sr dl'); const state = composer.handleKey('Shortcut'); assert.equal(state.committed, 'bite sr dl'); assert.equal(state.passThrough, true); });
test('period right after a chosen word is the burmese full stop', () => { typeAll(composer, 'ny kg lah'); composer.handleKey('Enter'); const state = composer.handleKey('.'); assert.equal(state.committed, '။'); assert.equal(state.passThrough, false); });
test('comma right after a picked word is the burmese comma', () => { typeAll(composer, 'bite'); composer.handleKey('1'); assert.equal(composer.handleKey(',').committed, '၊'); });
test('period after typing left as typed stays a period', () => { typeAll(composer, 'bite'); composer.handleKey('Tab'); assert.equal(composer.handleKey('.').passThrough, true); });
test('period after a space following a chosen word stays a period', () => { typeAll(composer, 'bite'); composer.handleKey('Enter'); composer.handleKey(' '); assert.equal(composer.handleKey('.').passThrough, true); });
test('flush keeps typing as typed', () => { typeAll(composer, 'bite'); composer.handleKey('ArrowDown'); const state = composer.flush(); assert.equal(state.committed, 'bite'); assert.equal(state.composition, ''); });
test('flush with nothing typed commits nothing', () => assert.equal(composer.flush().committed, ''));
test('arrow right moves the highlight along the row', () => { typeAll(composer, 'bite'); assert.equal(composer.handleKey('ArrowRight').highlight, 1); });
test('arrow left moves the highlight back', () => { typeAll(composer, 'bite'); composer.handleKey('ArrowRight'); assert.equal(composer.handleKey('ArrowLeft').highlight, 0); });
test('period after choosing an english suggestion stays a period', () => { typeAll(composer, 'hello'); composer.handleKey('Enter'); assert.equal(composer.handleKey('.').passThrough, true); });
test('enter on an english phrase keeps it english and acts as enter', () => { typeAll(composer, 'see you tomorrow'); const state = composer.handleKey('Enter'); assert.equal(state.committed, 'see you tomorrow'); assert.equal(state.passThrough, true); });
test('enter on burmese is swallowed so a second enter sends', () => { typeAll(composer, 'bite sr dl'); assert.equal(composer.handleKey('Enter').passThrough, false); });
