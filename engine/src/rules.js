import { normalizeToken } from './normalize.js';

const VOWELS = 'aeiou';
const TALL_AA_CONSONANTS = new Set(['ခ', 'ဂ', 'င', 'ဒ', 'ပ', 'ဝ']);
const KINZI_FOLLOWERS = new Set(['က', 'ခ', 'ဂ', 'ဃ']);
const INHERENT_ONLY_WEIGHT = 0.05;
const SKIP_WEIGHT = 0.000001;
const KINZI_WEIGHT = 1;
const NON_KINZI_WEIGHT = 0.8;
const MID_WORD_ONSET_WEIGHTS = { ng: 0.3 };
const BEAM_WIDTH = 12;
const MAX_CANDIDATES = 5;
const NORMALIZED_KEY_PENALTY = 0.9;

function groupByLatin(rows) {
  const groups = new Map();
  for (const [latin, burmese, weight] of rows) {
    if (!groups.has(latin)) groups.set(latin, []);
    groups.get(latin).push({ burmese: burmese === '-' ? '' : burmese, weight: Number(weight) });
  }
  return groups;
}

function applyTallAa(onset, rhyme) {
  return TALL_AA_CONSONANTS.has(onset) ? rhyme.replace('ာ', 'ါ') : rhyme;
}

export function createRules(ruleData) {
  const onsets = groupByLatin(ruleData.onsets);
  const rhymes = groupByLatin(ruleData.rhymes);
  const onsetLengths = [...new Set([...onsets.keys()].map(latin => latin.length))].sort((first, second) => second - first);
  const rhymeLengths = [...new Set([...rhymes.keys()].map(latin => latin.length))].sort((first, second) => second - first);

  function syllablesAt(word, position) {
    const results = [];
    const onsetOptions = [{ length: 0, glyphs: [{ burmese: 'အ', weight: 1 }] }];
    for (const length of onsetLengths) {
      if (position + length > word.length) continue;
      const latin = word.slice(position, position + length);
      const glyphs = onsets.get(latin);
      if (!glyphs) continue;
      const positionWeight = position > 0 ? (MID_WORD_ONSET_WEIGHTS[latin] ?? 1) : 1;
      onsetOptions.push({ length, glyphs: glyphs.map(glyph => ({ burmese: glyph.burmese, weight: glyph.weight * positionWeight })) });
    }
    for (const onset of onsetOptions) {
      const rhymeStart = position + onset.length;
      let matchedRhyme = false;
      for (const length of rhymeLengths) {
        if (rhymeStart + length > word.length) continue;
        const rhymeGlyphs = rhymes.get(word.slice(rhymeStart, rhymeStart + length));
        if (!rhymeGlyphs) continue;
        matchedRhyme = true;
        for (const onsetGlyph of onset.glyphs) {
          for (const rhymeGlyph of rhymeGlyphs) {
            results.push({
              end: rhymeStart + length,
              onset: onsetGlyph.burmese,
              burmese: onsetGlyph.burmese + applyTallAa(onsetGlyph.burmese, rhymeGlyph.burmese),
              weight: onsetGlyph.weight * rhymeGlyph.weight
            });
          }
        }
      }
      if (onset.length > 0 && !matchedRhyme && (rhymeStart >= word.length || !VOWELS.includes(word[rhymeStart]))) {
        for (const onsetGlyph of onset.glyphs) {
          results.push({ end: rhymeStart, onset: onsetGlyph.burmese, burmese: onsetGlyph.burmese, weight: onsetGlyph.weight * INHERENT_ONLY_WEIGHT });
        }
      }
    }
    return results;
  }

  function parse(word) {
    const states = Array.from({ length: word.length + 1 }, () => []);
    states[0].push({ burmese: '', logScore: 0 });
    for (let position = 0; position < word.length; position++) {
      const current = states[position].sort((first, second) => second.logScore - first.logScore).slice(0, BEAM_WIDTH);
      if (current.length === 0) continue;
      const syllables = syllablesAt(word, position);
      for (const state of current) {
        for (const syllable of syllables) {
          const logScore = state.logScore + Math.log(syllable.weight);
          const kinziPossible = state.burmese.endsWith('င်') && KINZI_FOLLOWERS.has(syllable.onset[0]);
          states[syllable.end].push({ burmese: state.burmese + syllable.burmese, logScore: kinziPossible ? logScore + Math.log(NON_KINZI_WEIGHT) : logScore });
          if (kinziPossible) {
            states[syllable.end].push({ burmese: state.burmese + '္' + syllable.burmese, logScore: logScore + Math.log(KINZI_WEIGHT) });
          }
        }
        states[position + 1].push({ burmese: state.burmese, logScore: state.logScore + Math.log(SKIP_WEIGHT) });
      }
    }
    return states[word.length].filter(state => state.burmese !== '');
  }

  function candidatesFor(token) {
    const best = new Map();
    normalizeToken(token).forEach((key, keyIndex) => {
      const penalty = keyIndex === 0 ? 0 : Math.log(NORMALIZED_KEY_PENALTY);
      for (const state of parse(key)) {
        const logScore = state.logScore + penalty;
        if (!best.has(state.burmese) || best.get(state.burmese) < logScore) best.set(state.burmese, logScore);
      }
    });
    return [...best.entries()]
      .sort((first, second) => second[1] - first[1])
      .slice(0, MAX_CANDIDATES)
      .map(([burmese, logScore]) => ({ burmese, score: Math.exp(logScore) }));
  }

  return { candidatesFor };
}
