const SHORTHAND = {
  ny: ['nay'],
  kg: ['kaung'],
  ll: ['lel'],
  dl: ['tal', 'dal'],
  tl: ['tal'],
  ml: ['mal'],
  nl: ['nal'],
  pl: ['pal'],
  sl: ['sal'],
  kl: ['kal'],
  yl: ['yal'],
  hl: ['hlal']
};

const CONSONANTS = '[bcdfghjklmnpqrstvwxyz]+';
const GENERIC_PATTERNS = [
  [new RegExp(`^(${CONSONANTS})r$`), ['ar']],
  [new RegExp(`^(${CONSONANTS})l$`), ['al', 'el']],
  [new RegExp(`^(${CONSONANTS})g$`), ['aung']],
  [new RegExp(`^(${CONSONANTS})w$`), ['aw']]
];

const VARIANT_RULES = [
  [/hs/g, 's'],
  [/ei/g, 'ay'],
  [/ey/g, 'ay'],
  [/ae/g, 'el'],
  [/ee/g, 'i'],
  [/oo/g, 'u'],
  [/ah$/, 'ar'],
  [/oh$/, 'o'],
  [/([^aeiouy])e$/, '$1el'],
  [/([^aeiour])a$/, '$1ar']
];

function collapseDoubles(word) {
  return word.replace(/([a-z])\1+/g, '$1');
}

const DOUBLED_VOWELS = [[/ee/g, 'i'], [/oo/g, 'u']];

function collapseWithVowels(word) {
  return collapseDoubles(DOUBLED_VOWELS.reduce((current, [pattern, replacement]) => current.replace(pattern, replacement), word));
}

function canonical(word) {
  return VARIANT_RULES.reduce((current, [pattern, replacement]) => current.replace(pattern, replacement), collapseWithVowels(word));
}

function expandShorthand(word) {
  if (SHORTHAND[word]) return SHORTHAND[word];
  for (const [pattern, endings] of GENERIC_PATTERNS) {
    const match = word.match(pattern);
    if (match) return endings.map(ending => match[1] + ending);
  }
  return [];
}

export function normalizeToken(token) {
  const keys = [];
  const add = key => { if (key && !keys.includes(key)) keys.push(key); };
  const lower = token.toLowerCase();
  add(lower);
  const collapsed = collapseWithVowels(lower);
  for (const form of [lower, collapsed]) {
    add(form);
    for (const expansion of expandShorthand(form)) add(expansion);
  }
  for (const key of [...keys]) add(canonical(key));
  return keys;
}
