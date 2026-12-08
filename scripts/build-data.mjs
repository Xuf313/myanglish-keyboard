import { readFileSync, writeFileSync, mkdirSync, existsSync, readdirSync } from 'node:fs';
import { parseTsv } from '../engine/src/tsv.js';

const root = new URL('../', import.meta.url);
const read = relativePath => parseTsv(readFileSync(new URL(relativePath, root), 'utf8'));

function dictionaryRows(relativePath) {
  return read(relativePath).map(([variants, burmese, weight]) => ({
    variants: variants.split('|').map(variant => variant.trim().toLowerCase()).filter(Boolean),
    burmese,
    weight: Number(weight)
  }));
}

function englishWordList(keepLine) {
  const lines = readFileSync(new URL('data/english-words.txt', root), 'utf8').split('\n').filter(keepLine);
  return [...new Set(lines.join(' ').split(/\s+/).filter(word => word && word !== '!').map(word => word.toLowerCase()))];
}

const openDirectory = new URL('data/open/', root);
const openFiles = existsSync(openDirectory) ? readdirSync(openDirectory) : [];

const coreDictionary = dictionaryRows('data/dictionary.tsv');
const openDictionary = openFiles.filter(name => name.endsWith('.dictionary.tsv')).flatMap(name => dictionaryRows(`data/open/${name}`));
const coreBurmese = new Set(coreDictionary.map(entry => entry.burmese));

const data = {
  dictionary: [...coreDictionary, ...openDictionary.filter(entry => !coreBurmese.has(entry.burmese))],
  bigrams: [
    ...read('data/bigrams.tsv'),
    ...openFiles.filter(name => name.endsWith('.bigrams.tsv')).flatMap(name => read(`data/open/${name}`))
  ].map(([previous, next, weight]) => [previous, next, Number(weight)]),
  english: read('data/english.tsv').map(([latin, burmese]) => [latin.toLowerCase(), burmese === '-' ? '' : burmese]),
  rules: { onsets: read('data/rules/onsets.tsv'), rhymes: read('data/rules/rhymes.tsv') },
  englishWords: englishWordList(line => !line.startsWith('#')),
  strongEnglishWords: englishWordList(line => line.startsWith('!'))
};

mkdirSync(new URL('dist/', root), { recursive: true });
writeFileSync(new URL('dist/data.json', root), JSON.stringify(data));
console.log(`dictionary ${data.dictionary.length}, bigrams ${data.bigrams.length}, english ${data.english.length}`);
