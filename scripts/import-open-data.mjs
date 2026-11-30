import { readFileSync, writeFileSync, mkdirSync } from 'node:fs';

const [sourcePath] = process.argv.slice(2);
if (!sourcePath) {
  console.error('usage: node scripts/import-open-data.mjs <path to myg2p.ver2.0.txt>');
  process.exit(1);
}

const ONSETS = {
  '': '', j: 'y', l: 'l', d: 'd', m: 'm', th: 'th', t: 't', b: 'b', n: 'n', z: 'z', s: 's', g: 'g', k: 'k', p: 'p',
  ky: 'ky', gy: 'gy', hs: 's', kh: 'kh', w: 'w', ht: 'ht', ch: 'ch', pj: 'py', mj: 'my', dh: 'th', sh: 'sh', hp: 'ph',
  bj: 'by', nh: 'hn', mh: 'hm', nj: 'ny', ng: 'ng', hpj: 'phy', h: 'h', r: 'r', lh: 'hl', thw: 'thw', gw: 'gw',
  khw: 'khw', jw: 'yw', bw: 'bw', tw: 'tw', kw: 'kw', mw: 'mw', dw: 'dw', mhj: 'hmy', hsw: 'sw', njh: 'hny', pw: 'pw',
  kyw: 'kyw', hpw: 'phw', htw: 'htw', nw: 'nw', shw: 'shw', lw: 'lw', sw: 'sw', lhw: 'hlw', zw: 'zw', dhw: 'thw',
  lj: 'ly', mhw: 'hmw', chw: 'chw', ngw: 'ngw', gyw: 'gyw', hw: 'hw', ngh: 'hng', lhj: 'hly', hn: 'hn', nhw: 'hnw',
  tr: 'tr', mjw: 'myw'
};

const RHYMES = {
  'a.': 'a', 'a-': 'a', a: 'ar', 'a:': 'ar', "e'": 'et', "a'": 'at', an: 'an', 'an:': 'an', 'an.': 'an',
  ei: 'ay', 'ei:': 'ay', 'ei.': 'ay', in: 'in', 'in:': 'in', 'in.': 'in', i: 'i', 'i:': 'i', 'i.': 'i',
  e: 'el', 'e:': 'el', 'e.': 'el', ou: 'o', 'ou:': 'o', 'ou.': 'o', "ou'": 'oke', "au'": 'out', "i'": 'it',
  u: 'u', 'u:': 'u', 'u.': 'u', aun: 'aung', 'aun:': 'aung', 'aun.': 'aung', "ei'": 'ate', o: 'aw', 'o:': 'aw',
  'o.': 'aw', oun: 'one', 'oun:': 'one', 'oun.': 'one', "ai'": 'ite', ain: 'ine', 'ain:': 'ine', 'ain.': 'ine',
  ein: 'ein', 'ein:': 'ein', 'ein.': 'ein', un: 'un', 'un:': 'un', 'un.': 'un', "u'": 'ut', au: 'aw', ai: 'ai'
};

const OPEN_WEIGHT = 60;
const MAX_SPACED_SYLLABLES = 4;

function toMyanglish(syllable) {
  const match = syllable.match(/^([^aeiou]*)(.*)$/);
  const onset = ONSETS[match[1]];
  const rhyme = RHYMES[match[2]];
  if (onset === undefined || rhyme === undefined) return null;
  return onset + rhyme;
}

const rows = [];
const seen = new Set();
for (const line of readFileSync(sourcePath, 'utf8').split('\n')) {
  const [, burmese, , romanized] = line.split('\t');
  if (!burmese || !romanized || !/^[က-႟]+$/.test(burmese)) continue;
  const syllables = romanized.trim().split(/\s+/).map(toMyanglish);
  if (syllables.some(syllable => syllable === null)) continue;
  const variants = [syllables.join('')];
  if (syllables.length > 1 && syllables.length <= MAX_SPACED_SYLLABLES) variants.push(syllables.join(' '));
  const key = `${variants[0]}\t${burmese}`;
  if (seen.has(key)) continue;
  seen.add(key);
  rows.push(`${variants.join('|')}\t${burmese}\t${OPEN_WEIGHT}`);
}

mkdirSync(new URL('../data/open/', import.meta.url), { recursive: true });
writeFileSync(
  new URL('../data/open/myg2p.dictionary.tsv', import.meta.url),
  `# Derived from myG2P ver2.0 by Ye Kyaw Thu et al. — CC BY-NC-SA 4.0 — https://github.com/ye-kyaw-thu/myG2P\n${rows.join('\n')}\n`
);
console.log(`wrote ${rows.length} rows`);
