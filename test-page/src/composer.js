const PICK_KEYS = ['1', '2', '3', '4', '5'];
const LITERAL_DIGIT_KEY = /^Alt\+([0-9])$/;
const ENDS_WITH_LETTER = /[A-Za-z]$/;
const COMMIT_SUFFIX = { '.': '။', ',': '၊' };
const LITERAL_KEY = /^[A-Za-z0-9\\']$/;
const SWALLOWED_KEYS = ['ArrowLeft', 'ArrowRight', 'Home', 'End', 'Delete', 'PageUp', 'PageDown'];

export function createComposer(engine) {
  let composition = '';
  let candidates = [];
  let highlight = 0;
  let english = false;

  function refresh() {
    candidates = composition.trim() === '' ? [] : engine.convert(composition).map(candidate => candidate.text);
    highlight = 0;
  }

  function state(committed = '', passThrough = false) {
    return { committed, composition, candidates: [...candidates], highlight, passThrough, english };
  }

  function commit(text, passThrough = false) {
    composition = '';
    refresh();
    return state(text, passThrough);
  }

  function selected() {
    return candidates[highlight] ?? composition;
  }

  function handleKey(key) {
    if (key === 'LanguageToggle') {
      const committedText = composition === '' ? '' : selected();
      composition = '';
      refresh();
      english = !english;
      return state(committedText);
    }
    if (english) return /^[A-Za-z]$/.test(key) ? state(key) : state('', true);
    const literalDigit = LITERAL_DIGIT_KEY.exec(key);
    if (composition === '') {
      if (literalDigit) return state(literalDigit[1]);
      if (LITERAL_KEY.test(key) && !/^[0-9]$/.test(key)) {
        composition = key;
        refresh();
        return state();
      }
      return state('', true);
    }
    if (literalDigit) {
      composition += literalDigit[1];
      refresh();
      return state();
    }
    if (PICK_KEYS.includes(key) && ENDS_WITH_LETTER.test(composition)) {
      const picked = candidates[PICK_KEYS.indexOf(key)];
      return picked === undefined ? state() : commit(picked);
    }
    if (LITERAL_KEY.test(key) || key === ' ') {
      composition += key;
      refresh();
      return state();
    }
    if (SWALLOWED_KEYS.includes(key)) return state();
    switch (key) {
      case 'Enter': return commit(selected());
      case 'Tab': return commit(composition);
      case 'Escape': return commit('');
      case 'Backspace':
        composition = composition.slice(0, -1);
        refresh();
        return state();
      case 'ArrowDown':
        highlight = Math.min(highlight + 1, Math.max(candidates.length - 1, 0));
        return state();
      case 'ArrowUp':
        highlight = Math.max(highlight - 1, 0);
        return state();
      default:
        if (COMMIT_SUFFIX[key]) return commit(selected() + COMMIT_SUFFIX[key]);
        if (key.length === 1 || key === 'Shortcut') return commit(selected(), true);
        return state('', true);
    }
  }

  return { handleKey };
}
