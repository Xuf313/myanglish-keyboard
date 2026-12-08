import { test, beforeEach } from 'node:test';
import assert from 'node:assert/strict';
import { createEngine } from '../../engine/src/index.js';
import { createComposer } from '../src/composer.js';
import { loadBuiltData } from '../../engine/test/helpers.js';

const engine = createEngine(loadBuiltData());
let composer;
beforeEach(() => { composer = createComposer(engine); });
const typeAll = (target, text) => { let state; for (const character of text) state = target.handleKey(character); return state; };

test('candidates update while typing', () => assert.equal(typeAll(composer, 'bite').candidates[0], 'ဗိုက်'));
test('composition clears after commit', () => { typeAll(composer, 'bite'); assert.equal(composer.handleKey('Enter').composition, ''); });
test('enter with empty composition passes through', () => assert.equal(composer.handleKey('Enter').passThrough, true));
test('digit right after a letter picks', () => { typeAll(composer, 'bite'); assert.equal(composer.handleKey('2').committed, engine.convert('bite')[1].text); });
test('digit six after a letter is typed', () => { typeAll(composer, 'bite'); assert.equal(composer.handleKey('7').composition, 'bite7'); });
test('option digit after a letter is typed', () => { typeAll(composer, 'm'); const state = composer.handleKey('Alt+2'); assert.equal(state.composition, 'm2'); assert.equal(state.committed, ''); });
test('option digit with empty composition inserts the digit', () => { const state = composer.handleKey('Alt+1'); assert.equal(state.committed, '1'); assert.equal(state.passThrough, false); });
test('tab with empty composition passes through', () => assert.equal(composer.handleKey('Tab').passThrough, true));
test('backspace edits', () => { typeAll(composer, 'bite'); assert.equal(composer.handleKey('Backspace').composition, 'bit'); });
test('backspace with empty composition passes through', () => assert.equal(composer.handleKey('Backspace').passThrough, true));
test('arrow up stops at first', () => { typeAll(composer, 'bite'); assert.equal(composer.handleKey('ArrowUp').highlight, 0); });
test('space with empty composition passes through', () => assert.equal(composer.handleKey(' ').passThrough, true));
test('digit with empty composition passes through', () => assert.equal(composer.handleKey('3').passThrough, true));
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
test('period without choosing keeps typing then passes through', () => { typeAll(composer, 'lah'); const state = composer.handleKey('.'); assert.equal(state.committed, 'lah'); assert.equal(state.passThrough, true); });
test('other punctuation keeps typing then passes through', () => { typeAll(composer, 'lah'); const state = composer.handleKey('?'); assert.equal(state.committed, 'lah'); assert.equal(state.passThrough, true); });
test('shortcut keeps typing then passes through', () => { typeAll(composer, 'bite'); const state = composer.handleKey('Shortcut'); assert.equal(state.committed, 'bite'); assert.equal(state.passThrough, true); });
test('comma right after a picked word is the burmese comma', () => { typeAll(composer, 'bite'); composer.handleKey('1'); assert.equal(composer.handleKey(',').committed, '၊'); });
test('period after typing left as typed stays a period', () => { typeAll(composer, 'bite'); composer.handleKey('Tab'); assert.equal(composer.handleKey('.').passThrough, true); });
test('flush keeps typing as typed', () => { typeAll(composer, 'bite'); composer.handleKey('ArrowDown'); const state = composer.flush(); assert.equal(state.committed, 'bite'); assert.equal(state.composition, ''); });
test('flush with nothing typed commits nothing', () => assert.equal(composer.flush().committed, ''));
test('arrow right moves the highlight along the row', () => { typeAll(composer, 'bite'); assert.equal(composer.handleKey('ArrowRight').highlight, 1); });
test('arrow left moves the highlight back', () => { typeAll(composer, 'bite'); composer.handleKey('ArrowRight'); assert.equal(composer.handleKey('ArrowLeft').highlight, 0); });
test('arrow moves highlight then space takes it', () => { typeAll(composer, 'bite'); composer.handleKey('ArrowDown'); assert.equal(composer.handleKey(' ').committed, engine.convert('bite')[1].text); });
test('space chooses the highlighted burmese word without a space', () => { typeAll(composer, 'zay'); const state = composer.handleKey(' '); assert.equal(state.committed, 'ဈေး'); assert.equal(state.passThrough, false); });
test('space after an english word keeps it and types the space', () => { typeAll(composer, 'hello'); const state = composer.handleKey(' '); assert.equal(state.committed, 'hello'); assert.equal(state.passThrough, true); });
test('space chooses the arrowed suggestion', () => { typeAll(composer, 'zay'); composer.handleKey('ArrowRight'); assert.equal(composer.handleKey(' ').committed, engine.convert('zay')[1].text); });
test('previous burmese word guides the next', () => { typeAll(composer, 'zay '); assert.equal(typeAll(composer, 'kya').candidates[0], 'ကျ'); });
test('second space after a burmese word types a space', () => { typeAll(composer, 'zay '); assert.equal(composer.handleKey(' ').passThrough, true); });
test('hint survives a typed space', () => { typeAll(composer, 'zay  '); assert.equal(typeAll(composer, 'kya').candidates[0], 'ကျ'); });
test('english context keeps both-language words english', () => { typeAll(composer, 'lets '); assert.deepEqual(typeAll(composer, 'go').candidates, []); });
test('sentence-start english I has no suggestions', () => assert.deepEqual(typeAll(composer, 'I').candidates, []));
test('backslash word plus space types it without the backslash', () => { typeAll(composer, '\\Htet'); const state = composer.handleKey(' '); assert.equal(state.committed, 'Htet'); assert.equal(state.passThrough, true); });
test('enter keeps the letters of a myanglish word', () => { typeAll(composer, 'zay'); const state = composer.handleKey('Enter'); assert.equal(state.committed, 'zay'); assert.equal(state.passThrough, false); });
test('enter on english keeps it and acts as enter', () => { typeAll(composer, 'tomorrow'); const state = composer.handleKey('Enter'); assert.equal(state.committed, 'tomorrow'); assert.equal(state.passThrough, true); });
test('flush forgets the previous word', () => { typeAll(composer, 'lets '); composer.flush(); assert.ok(typeAll(composer, 'go').candidates.length > 0); });
test('punctuation forgets the previous word', () => { typeAll(composer, 'lets '); composer.handleKey('?'); assert.ok(typeAll(composer, 'go').candidates.length > 0); });
test('period after a space-chosen word is the burmese full stop', () => { typeAll(composer, 'zay '); const state = composer.handleKey('.'); assert.equal(state.committed, '။'); assert.equal(state.passThrough, false); });
test('period after a space following a chosen word stays a period', () => { typeAll(composer, 'zay  '); assert.equal(composer.handleKey('.').passThrough, true); });
test('period after an english word stays a period', () => { typeAll(composer, 'hello '); assert.equal(composer.handleKey('.').passThrough, true); });
test('space does not extend the word', () => { typeAll(composer, 'hello '); assert.equal(composer.handleKey('a').composition, 'a'); });
test('english word right after a burmese word gets a space before it', () => { typeAll(composer, 'tl '); const state = typeAll(composer, 'hello '); assert.equal(state.committed, ' hello'); assert.equal(state.passThrough, true); });
test('english word after a typed space gets no extra space', () => { typeAll(composer, 'tl  '); assert.equal(typeAll(composer, 'hello ').committed, 'hello'); });
test('two-word entry continues from the chosen first word', () => { typeAll(composer, 'a '); assert.equal(typeAll(composer, 'yan').candidates[0], 'ရမ်း'); });
test('enter on english right after a burmese word adds the space before it', () => { typeAll(composer, 'akhu '); typeAll(composer, 'typing'); const state = composer.handleKey('Enter'); assert.equal(state.committed, ' typing'); assert.equal(state.passThrough, true); });
test('punctuation on english right after a burmese word adds the space before it', () => { typeAll(composer, 'akhu '); typeAll(composer, 'typing'); assert.equal(composer.handleKey('?').committed, ' typing'); });
test('flush never adds a space', () => { typeAll(composer, 'akhu '); typeAll(composer, 'typing'); assert.equal(composer.flush().committed, 'typing'); });
