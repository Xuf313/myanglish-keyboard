const PICK_KEYS = ['1', '2', '3', '4', '5'];
const LITERAL_DIGIT_KEY = /^Alt\+([0-9])$/;
const ENDS_WITH_LETTER = /[A-Za-z]$/;
const BURMESE_MARKS = { '.': '။', ',': '၊' };
const LITERAL_KEY = /^[A-Za-z0-9\\']$/;
const SWALLOWED_KEYS = ['Home', 'End', 'Delete', 'PageUp', 'PageDown'];
const BURMESE_LETTER = /[က-႟]/;
const ENDS_TYPING_KEYS = ['Shortcut', 'Tab', 'Escape'];
const HISTORY_WORDS = 3;

export function createComposer(engine) {
  let composition = '';
  let candidates = [];
  let highlight = 0;
  let justChoseBurmese = false;
  let history = [];
  let startedAfterBurmese = false;

  function refresh() {
    candidates = composition === '' ? [] : engine.convert(composition, { history }).map(candidate => candidate.text);
    highlight = 0;
  }

  function state(committed = '', passThrough = false) {
    return { committed, composition, candidates: [...candidates], highlight, passThrough };
  }

  function commit(text, passThrough = false, chosen = false) {
    history = [...history, { typed: composition, chosen: text.trim() }].slice(-HISTORY_WORDS);
    composition = '';
    refresh();
    justChoseBurmese = chosen;
    return state(text, passThrough);
  }

  function spacedAfterBurmese(text) {
    return startedAfterBurmese ? ` ${text}` : text;
  }

  function keepTyped(passThrough = false) {
    return commit(spacedAfterBurmese(composition), passThrough);
  }

  function endWord(passThrough) {
    const result = keepTyped(passThrough);
    history = [];
    return result;
  }

  function pick(index) {
    return index < candidates.length ? commit(candidates[index], false, BURMESE_LETTER.test(candidates[index])) : state();
  }

  function finishWithSpace() {
    const chosen = candidates.length === 0 ? composition : candidates[highlight];
    if (BURMESE_LETTER.test(chosen)) return commit(chosen, false, true);
    return commit(spacedAfterBurmese(chosen), true);
  }

  function flush() {
    const result = composition === '' ? state() : commit(composition);
    history = [];
    return result;
  }

  function handleKey(key) {
    const literalDigit = LITERAL_DIGIT_KEY.exec(key);
    if (composition === '') {
      const followsChoice = justChoseBurmese;
      justChoseBurmese = false;
      if (key === ' ') return state('', true);
      if (LITERAL_KEY.test(key) && !/^[0-9]$/.test(key)) {
        startedAfterBurmese = followsChoice;
        composition = key;
        refresh();
        return state();
      }
      history = [];
      if (followsChoice && BURMESE_MARKS[key]) return state(BURMESE_MARKS[key]);
      if (literalDigit) return state(literalDigit[1]);
      return state('', true);
    }
    if (literalDigit) {
      composition += literalDigit[1];
      refresh();
      return state();
    }
    if (PICK_KEYS.includes(key) && ENDS_WITH_LETTER.test(composition)) {
      return pick(PICK_KEYS.indexOf(key));
    }
    if (key === ' ') return finishWithSpace();
    if (LITERAL_KEY.test(key)) {
      composition += key;
      refresh();
      return state();
    }
    if (SWALLOWED_KEYS.includes(key)) return state();
    switch (key) {
      case 'Enter':
        return candidates.length === 0 ? endWord(true) : keepTyped();
      case 'Backspace':
        composition = composition.slice(0, -1);
        refresh();
        return state();
      case 'ArrowRight':
      case 'ArrowDown':
        highlight = Math.min(highlight + 1, Math.max(candidates.length - 1, 0));
        return state();
      case 'ArrowLeft':
      case 'ArrowUp':
        highlight = Math.max(highlight - 1, 0);
        return state();
      default:
        if (key.length === 1 || ENDS_TYPING_KEYS.includes(key)) return endWord(true);
        return state('', true);
    }
  }

  return { handleKey, pick, flush };
}
