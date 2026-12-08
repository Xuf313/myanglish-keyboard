import { normalizeToken } from './normalize.js';

const NON_EXACT_KEY_PENALTY = 0.8;
const MAX_KEY_COMBINATIONS = 256;

function keyCombinations(tokens) {
  let combinations = [{ key: '', penalty: 1 }];
  for (const token of tokens) {
    const keys = normalizeToken(token);
    const next = [];
    for (const combination of combinations) {
      keys.forEach((key, keyIndex) => {
        next.push({
          key: combination.key === '' ? key : `${combination.key} ${key}`,
          penalty: combination.penalty * (keyIndex === 0 ? 1 : NON_EXACT_KEY_PENALTY)
        });
      });
    }
    combinations = next.slice(0, MAX_KEY_COMBINATIONS);
  }
  return combinations;
}

const ENDINGS = [
  ['ies', ['y']], ['ied', ['y']], ['ing', ['', 'e']], ['ed', ['', 'e']], ['es', ['']], ['s', ['']],
  ['ly', ['']], ['er', ['', 'e']], ['est', ['', 'e']]
];

function englishStems(word) {
  const stems = [word];
  for (const [ending, replacements] of ENDINGS) {
    if (!word.endsWith(ending) || word.length - ending.length < 2) continue;
    const base = word.slice(0, -ending.length);
    for (const replacement of replacements) stems.push(base + replacement);
    if (/([bcdfgklmnprstvz])\1$/.test(base)) stems.push(base.slice(0, -1));
  }
  return stems;
}

export function createLexicon(data) {
  const index = new Map();
  for (const entry of data.dictionary) {
    for (const variant of entry.variants) {
      for (const { key, penalty } of keyCombinations(variant.split(/\s+/))) {
        if (!index.has(key)) index.set(key, new Map());
        const matches = index.get(key);
        const score = entry.weight * penalty;
        if ((matches.get(entry.burmese) ?? 0) < score) matches.set(entry.burmese, score);
      }
    }
  }

  const bigrams = new Map(data.bigrams.map(([previous, next, weight]) => [`${previous}\t${next}`, weight]));
  const english = new Map(data.english);
  const commonEnglish = new Set(data.englishWords ?? []);
  const strongEnglish = new Set(data.strongEnglishWords ?? []);

  function lookup(tokens) {
    const results = new Map();
    for (const { key, penalty } of keyCombinations(tokens)) {
      const matches = index.get(key);
      if (!matches) continue;
      for (const [burmese, score] of matches) {
        const weighted = score * penalty;
        if ((results.get(burmese) ?? 0) < weighted) results.set(burmese, weighted);
      }
    }
    return [...results.entries()]
      .sort((first, second) => second[1] - first[1])
      .map(([burmese, weight]) => ({ burmese, weight }));
  }

  function bigramWeight(previousBurmese, burmese) {
    return bigrams.get(`${previousBurmese}\t${burmese}`) ?? 0;
  }

  function englishFor(latin) {
    const value = english.get(latin.toLowerCase());
    return value === undefined ? null : value;
  }

  function isCommonEnglish(word) {
    return englishStems(word.toLowerCase()).some(stem => commonEnglish.has(stem));
  }

  function isStrongEnglish(word) {
    return strongEnglish.has(word.toLowerCase());
  }

  return { lookup, bigramWeight, englishFor, isCommonEnglish, isStrongEnglish };
}
