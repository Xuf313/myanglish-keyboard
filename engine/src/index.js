import { createLexicon } from './lexicon.js';
import { createRules } from './rules.js';
import { createConverter } from './convert.js';

export function createEngine(data, options = {}) {
  const lexicon = createLexicon(data);
  const rules = createRules(data.rules);
  return createConverter({ lexicon, rules, isEnglishWord: options.isEnglishWord });
}
