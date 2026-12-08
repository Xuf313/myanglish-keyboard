import { tokenize } from './tokenize.js';

const MAX_SPAN = 4;
const BEAM_WIDTH = 20;
const MAX_CANDIDATES = 5;
const MAX_WEIGHT = 1000;
const PIECE_PENALTY = -1;
const RULE_PENALTY = -6;
const LATIN_PENALTY = -3;
const TRANSLITERATION_SCORE = Math.log(0.5);
const BIGRAM_SCALE = 50;
const MIN_SPLIT_PIECE = 2;
const SCORE_PRECISION = 1e6;
const BURMESE_LETTER = /[\u1000-\u109F]/;
const CONTEXT_WORDS = 3;

function compareRanked([, first], [, second]) {
  return Math.round(second.logScore * SCORE_PRECISION) - Math.round(first.logScore * SCORE_PRECISION);
}

export function createConverter({ lexicon, rules, isEnglishWord = () => false }) {
  const spanCache = new Map();
  const splitCache = new Map();

  function dictionaryOptions(words) {
    return lexicon.lookup(words).map(match => ({
      text: match.burmese,
      latin: false,
      source: 'dictionary',
      logScore: Math.log(match.weight / MAX_WEIGHT)
    }));
  }

  function splitIntoKnownWords(word) {
    if (splitCache.has(word)) return splitCache.get(word);
    let best = null;
    if (lexicon.lookup([word]).length > 0) {
      best = { words: [word], weight: lexicon.lookup([word])[0].weight };
    } else {
      for (let cut = MIN_SPLIT_PIECE; cut <= word.length - MIN_SPLIT_PIECE; cut++) {
        const left = lexicon.lookup([word.slice(0, cut)]);
        if (left.length === 0) continue;
        const right = splitIntoKnownWords(word.slice(cut));
        if (!right) continue;
        const weight = Math.min(left[0].weight, right.weight);
        if (!best || weight > best.weight) best = { words: [word.slice(0, cut), ...right.words], weight };
      }
    }
    splitCache.set(word, best);
    return best;
  }

  function splitOption(word) {
    const split = splitIntoKnownWords(word);
    if (!split || split.words.length < 2) return null;
    const matches = split.words.map(piece => lexicon.lookup([piece])[0]);
    return {
      text: matches.map(match => match.burmese).join(''),
      latin: false,
      source: 'dictionary',
      logScore: matches.reduce((total, match) => total + Math.log(match.weight / MAX_WEIGHT), 0) + PIECE_PENALTY * (matches.length - 1)
    };
  }

  function optionsForSpan(tokens, start, length) {
    const spanTokens = tokens.slice(start, start + length);
    if (spanTokens.some(token => token.keepLatin || token.isDigits)) {
      if (length > 1) return [];
      return [{ text: spanTokens[0].text, latin: true, source: 'fixed', logScore: 0 }];
    }
    const words = spanTokens.map(token => token.text);
    const cacheKey = spanTokens.map(token => token.original).join(' ');
    if (spanCache.has(cacheKey)) return spanCache.get(cacheKey);
    const options = dictionaryOptions(words);
    if (length === 1) {
      if (wordKind(spanTokens[0]) === 'english') options.unshift({ text: spanTokens[0].original, latin: true, source: 'english', logScore: 0 });
      if (options.length === 0) {
        const split = splitOption(words[0]);
        if (split) options.push(split);
      }
      const english = lexicon.englishFor(words[0]);
      if (english !== null) {
        options.push({ text: words[0], latin: true, source: 'mixed', logScore: LATIN_PENALTY });
        if (english !== '') options.push({ text: english, latin: false, source: 'dictionary', logScore: TRANSLITERATION_SCORE });
      }
      for (const candidate of rules.candidatesFor(words[0])) {
        options.push({ text: candidate.burmese, latin: false, source: 'rules', logScore: RULE_PENALTY + Math.log(candidate.score) });
      }
      if (options.length === 0) options.push({ text: words[0], latin: true, source: 'fixed', logScore: LATIN_PENALTY });
    }
    spanCache.set(cacheKey, options);
    return options;
  }

  function bigramBonus(previous, option) {
    if (!previous || previous.latin || option.latin) return 0;
    return Math.log(1 + lexicon.bigramWeight(previous.text, option.text) / BIGRAM_SCALE);
  }

  function render(pieces) {
    return pieces.reduce((text, piece, index) => {
      if (index === 0) return piece.text;
      const separator = piece.latin || pieces[index - 1].latin ? ' ' : '';
      return text + separator + piece.text;
    }, '');
  }

  function sourceOf(pieces) {
    if (pieces.some(piece => piece.source === 'mixed' || piece.source === 'english')) return 'mixed';
    if (pieces.some(piece => piece.source === 'rules')) return 'rules';
    return 'dictionary';
  }

  const kindCache = new Map();

  function wordKind(token) {
    if (token.keepLatin || token.isDigits) return 'neutral';
    if (!kindCache.has(token.text)) kindCache.set(token.text, classifyWord(token.text));
    return kindCache.get(token.text);
  }

  function classifyWord(word) {
    if (lexicon.isStrongEnglish(word)) return 'english';
    if (word.length < 2) return 'neutral';
    if (!lexicon.isCommonEnglish(word) && !isEnglishWord(word)) return 'myanglish';
    return lexicon.lookup([word]).length > 0 ? 'both' : 'english';
  }

  function isEnglishPhrase(tokens) {
    const kinds = tokens.map(wordKind);
    return kinds.includes('english') && !kinds.includes('myanglish');
  }

  function convert(input, { history = [] } = {}) {
    const tokens = tokenize(input);
    if (tokens.length === 0) return [];
    if (isEnglishPhrase(tokens)) return [];
    const last = history.at(-1);
    if (!last || !BURMESE_LETTER.test(last.chosen)) {
      const previousToken = last ? tokenize(last.chosen).at(-1) : undefined;
      if (previousToken && isEnglishPhrase([previousToken, ...tokens])) return [];
      return convertTokens(tokens);
    }
    const own = convertTokens(tokens, { text: last.chosen, latin: false });
    const merged = new Map();
    for (const candidate of [...continuations(input, history), ...own]) {
      if (!merged.has(candidate.text)) merged.set(candidate.text, candidate);
    }
    return [...merged.values()].slice(0, MAX_CANDIDATES);
  }

  function continuations(input, history) {
    for (let count = Math.min(CONTEXT_WORDS, history.length); count >= 1; count--) {
      const recent = history.slice(-count);
      if (!recent.every(word => BURMESE_LETTER.test(word.chosen))) continue;
      const chosenSoFar = recent.map(word => word.chosen).join('');
      const found = convert([...recent.map(word => word.typed), input].join(' '))
        .filter(candidate => candidate.text.startsWith(chosenSoFar) && BURMESE_LETTER.test(candidate.text.slice(chosenSoFar.length)))
        .map(candidate => ({ ...candidate, text: candidate.text.slice(chosenSoFar.length), source: 'context' }));
      if (found.length > 0) return found;
    }
    return [];
  }

  function convertTokens(tokens, previousPiece = null) {
    const states = Array.from({ length: tokens.length + 1 }, () => []);
    states[0].push({ pieces: [], logScore: 0 });
    for (let position = 0; position < tokens.length; position++) {
      const current = states[position].sort((first, second) => second.logScore - first.logScore).slice(0, BEAM_WIDTH);
      for (let length = 1; length <= MAX_SPAN && position + length <= tokens.length; length++) {
        const options = optionsForSpan(tokens, position, length);
        for (const state of current) {
          const previous = state.pieces.at(-1) ?? previousPiece;
          for (const option of options) {
            states[position + length].push({
              pieces: [...state.pieces, option],
              logScore: state.logScore + option.logScore + PIECE_PENALTY + bigramBonus(previous, option)
            });
          }
        }
      }
    }
    const best = new Map();
    for (const state of states[tokens.length]) {
      const text = render(state.pieces);
      if (!best.has(text) || best.get(text).logScore < state.logScore) best.set(text, { logScore: state.logScore, source: sourceOf(state.pieces) });
    }
    return [...best.entries()]
      .sort(compareRanked)
      .slice(0, MAX_CANDIDATES)
      .map(([text, { logScore, source }]) => ({ text, score: Math.exp(logScore), source }));
  }

  return { convert };
}
