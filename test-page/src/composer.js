const PICK_KEYS = ['1', '2', '3', '4', '5'];
const LITERAL_DIGIT_KEY = /^Alt\+([0-9])$/;
const ENDS_WITH_LETTER = /[A-Za-z]$/;
const BURMESE_MARKS = { '.': '။', ',': '၊' };
const LITERAL_KEY = /^[A-Za-z0-9\\']$/;
const SWALLOWED_KEYS = ['Home', 'End', 'Delete', 'PageUp', 'PageDown'];
const BURMESE_LETTER = /[က-႟]/;
const ENDS_TYPING_KEYS = ['Shortcut', 'Tab', 'Escape'];
const HISTORY_WORDS = 3;
const KEEP_WORD_KEY = 'CapsLock';

export function createComposer(engine) {
  let composition = '';
  let candidates = [];
  let highlight = 0;
  let justChoseBurmese = false;
  let history = [];
  let startedAfterBurmese = false;
  let finished = null;
  let finishedBeforeWord = null;
  let burmeseBeforeCursor = null;

  function refresh() {
    candidates = composition === '' ? [] : engine.convert(composition, { history }).map(candidate => candidate.text);
    highlight = 0;
  }

  function state(committed = '', passThrough = false, reopened = '') {
    return { committed, composition, candidates: [...candidates], highlight, passThrough, reopened };
  }

  function commit(text, passThrough = false, chosen = false) {
    finished = { typed: composition, text: startedAfterBurmese && text.startsWith(' ') ? text.slice(1) : text, trailing: '', history, before: finishedBeforeWord };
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
    const result = commit(spacedAfterBurmese(chosen), true);
    addTrailing(' ');
    return result;
  }

  function flush() {
    const result = composition === '' ? state() : commit(composition);
    history = [];
    finished = null;
    return result;
  }

  function addTrailing(text) {
    if (finished) finished = { ...finished, trailing: finished.trailing + text };
  }

  function deletesTrailingFirst() {
    return finished.trailing.length > 1 || (finished.trailing !== '' && BURMESE_LETTER.test(finished.text));
  }

  function reopenText() {
    return finished && !deletesTrailingFirst() ? finished.text + finished.trailing : null;
  }

  function noteTextBeforeCursor(text) {
    burmeseBeforeCursor = BURMESE_LETTER.test(text);
  }

  function forgetFinishedWord() {
    finished = null;
  }

  function forgetAfter(result) {
    finished = null;
    return result;
  }

  function backspaceIntoFinished() {
    if (deletesTrailingFirst()) {
      finished = { ...finished, trailing: finished.trailing.slice(0, -1) };
      return state('', true);
    }
    const reopened = finished.text + finished.trailing;
    composition = finished.typed;
    history = finished.history;
    finishedBeforeWord = finished.before;
    finished = null;
    startedAfterBurmese = false;
    refresh();
    return state('', false, reopened);
  }

  function handleKey(key) {
    const literalDigit = LITERAL_DIGIT_KEY.exec(key);
    if (composition === '') {
      const followsChoice = justChoseBurmese;
      const followsBurmeseText = burmeseBeforeCursor;
      const afterBurmese = followsBurmeseText ?? followsChoice;
      justChoseBurmese = false;
      burmeseBeforeCursor = null;
      if (key === 'Backspace' && finished) return backspaceIntoFinished();
      if (key === KEEP_WORD_KEY) {
        justChoseBurmese = followsChoice;
        burmeseBeforeCursor = followsBurmeseText;
        return state('', true);
      }
      if (key === ' ') {
        addTrailing(' ');
        return state('', true);
      }
      if (LITERAL_KEY.test(key) && !/^[0-9]$/.test(key)) {
        finishedBeforeWord = finished;
        finished = null;
        startedAfterBurmese = afterBurmese;
        composition = key;
        refresh();
        return state();
      }
      history = [];
      const inserted = afterBurmese && BURMESE_MARKS[key] ? BURMESE_MARKS[key] : literalDigit ? literalDigit[1] : '';
      if (inserted !== '') {
        addTrailing(inserted);
        return state(inserted);
      }
      if (key.length === 1) addTrailing(key);
      else finished = null;
      return state('', true);
    }
    if (literalDigit) {
      composition += literalDigit[1];
      refresh();
      return state();
    }
    if (PICK_KEYS.indexOf(key) >= 0 && PICK_KEYS.indexOf(key) < candidates.length && ENDS_WITH_LETTER.test(composition)) {
      return pick(PICK_KEYS.indexOf(key));
    }
    if (key === ' ') return finishWithSpace();
    if (LITERAL_KEY.test(key)) {
      composition += key;
      refresh();
      return state();
    }
    if (SWALLOWED_KEYS.includes(key)) return state();
    if (key === KEEP_WORD_KEY) return keepTyped();
    switch (key) {
      case 'Enter':
        if (candidates.length > 0) return keepTyped();
        return forgetAfter(endWord(true));
      case 'Backspace':
        composition = composition.slice(0, -1);
        if (composition === '') {
          finished = finishedBeforeWord;
          justChoseBurmese = startedAfterBurmese;
        }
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
        if (key.length === 1) {
          const result = endWord(true);
          addTrailing(key);
          return result;
        }
        if (ENDS_TYPING_KEYS.includes(key)) return forgetAfter(endWord(true));
        return state('', true);
    }
  }

  return { handleKey, pick, flush, reopenText, forgetFinishedWord, noteTextBeforeCursor, typed: () => composition };
}
