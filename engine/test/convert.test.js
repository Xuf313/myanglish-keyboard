import { test } from 'node:test';
import assert from 'node:assert/strict';
import { createEngine } from '../src/index.js';
import { loadBuiltData } from './helpers.js';

const engine = createEngine(loadBuiltData());
const top = input => engine.convert(input)[0].text;
const texts = input => engine.convert(input).map(candidate => candidate.text);

test('ny kg lah', () => assert.equal(top('ny kg lah'), 'နေကောင်းလား'));
test('case-insensitive', () => assert.deepEqual(texts('Ny Kg Lah'), texts('ny kg lah')));
test('bite sr dl', () => assert.equal(top('bite sr dl'), 'ဗိုက်ဆာတယ်'));
test('br srr ma ll', () => assert.equal(top('br srr ma ll'), 'ဘာစားမလဲ'));
test('mingalar par', () => assert.equal(top('mingalar par'), 'မင်္ဂလာပါ'));
test('kyay zu tin bar dl', () => assert.equal(top('kyay zu tin bar dl'), 'ကျေးဇူးတင်ပါတယ်'));
test('ma thi bu', () => assert.equal(top('ma thi bu'), 'မသိဘူး'));
test('unspaced shorthand', () => assert.equal(top('nykg lah'), 'နေကောင်းလား'));
test('bite alone', () => assert.equal(top('bite'), 'ဗိုက်'));
test('backslash word', () => assert.equal(top('\\Htet ny kg lah'), 'Htet နေကောင်းလား'));
test('mixed english offered', () => {
  const list = texts('ok ny kg lah');
  assert.ok(list.includes('ok နေကောင်းလား'), list.join(' / '));
  assert.ok(list.includes('အိုကေနေကောင်းလား') || list.includes('အိုကေ နေကောင်းလား'), list.join(' / '));
});
test('burmese ranks above latin', () => assert.equal(engine.convert('ok ny kg lah')[0].source === 'mixed', false));
test('unknown never empty', () => assert.ok(engine.convert('xyzq').length > 0));
test('digits pass through', () => assert.ok(top('2 yauk').startsWith('2')));
test('empty', () => assert.deepEqual(engine.convert(''), []));
test('max five', () => assert.ok(engine.convert('nay').length <= 5));
test('no duplicates', () => { const list = texts('nay'); assert.equal(new Set(list).size, list.length); });
test('30 tokens under 50ms', () => {
  engine.convert('ny kg');
  const started = performance.now();
  engine.convert(Array(30).fill('ny kg').join(' '));
  assert.ok(performance.now() - started < 50, String(performance.now() - started));
});
test('bare consonant gives burmese', () => { for (const letter of 'bcdfhjknqrsvwxyz') assert.ok(engine.convert(letter).length > 0, letter); });
test('trailing partial word keeps phrase', () => assert.ok(top('ny kg x').startsWith('နေကောင်း')));
test('lone backslash passes through', () => assert.ok(engine.convert('ny kg lah \\').length > 0));
test('unconvertible token passes through as latin', () => assert.ok(top("ny ' kg").includes("'")));
test('equal scores ordered by text', () => { const list = engine.convert('ya par tal ya par tal').map(candidate => candidate.text); assert.ok(list.indexOf('ရပါတယ်ရာပါတယ်') < list.indexOf('ရာပါတယ်ရပါတယ်')); });
