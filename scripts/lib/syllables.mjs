const SYLLABLE_START = /(?<!္)[က-အဣ-ဪဿ](?!့?[်္])/g;

export function splitBurmeseSyllables(word) {
  const starts = [...word.matchAll(SYLLABLE_START)].map(match => match.index);
  if (starts.length === 0 || starts[0] !== 0) starts.unshift(0);
  return starts.map((start, index) => word.slice(start, starts[index + 1])).filter(Boolean);
}

export function rankSyllableSpellings(wordRows, { minimumCount, maximumPerKey, minimumWeight, maximumWeight }) {
  const tally = new Map();
  for (const { spacedLatin, burmese } of wordRows) {
    const latinSyllables = spacedLatin.split(' ');
    const burmeseSyllables = splitBurmeseSyllables(burmese);
    if (latinSyllables.length !== burmeseSyllables.length) continue;
    latinSyllables.forEach((latin, index) => {
      const spellings = tally.get(latin) ?? new Map();
      spellings.set(burmeseSyllables[index], (spellings.get(burmeseSyllables[index]) ?? 0) + 1);
      tally.set(latin, spellings);
    });
  }
  const rows = [];
  for (const [latin, spellings] of tally) {
    const ranked = [...spellings].filter(([, count]) => count >= minimumCount).sort((first, second) => second[1] - first[1]).slice(0, maximumPerKey);
    const total = ranked.reduce((sum, [, count]) => sum + count, 0);
    for (const [burmese, count] of ranked) {
      rows.push({ latin, burmese, weight: Math.round(minimumWeight + (maximumWeight - minimumWeight) * count / total) });
    }
  }
  return rows;
}
