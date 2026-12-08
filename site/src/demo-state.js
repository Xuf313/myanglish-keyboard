const PICK_KEYS = ['1', '2', '3', '4', '5'];
const ENDS_WITH_LETTER = /[A-Za-z]$/;
const BURMESE_MARKS = { '.': '။', ',': '၊' };
const BURMESE_LETTER = /[\u1000-\u109F]/;

export function pickIndexFor(key, input) {
  return PICK_KEYS.includes(key) && ENDS_WITH_LETTER.test(input) ? PICK_KEYS.indexOf(key) : -1;
}

export function createDemoState(engine) {
  let output = '';
  let input = '';
  let candidates = [];
  let highlight = 0;
  let justChoseBurmese = false;
  let previous = '';

  const view = () => ({ output, input, candidates: [...candidates], highlight });

  function setInput(text) {
    input = text;
    candidates = text.trim() === '' ? [] : engine.convert(text, { previous }).map(candidate => candidate.text);
    highlight = 0;
    return view();
  }

  function insert(text, chosen = false, word = text) {
    output += text;
    justChoseBurmese = chosen;
    previous = word.trim();
    return setInput('');
  }

  function space() {
    if (input.trim() === '') {
      output += ' ';
      justChoseBurmese = false;
      return setInput('');
    }
    const chosen = candidates.length === 0 ? input.trim() : candidates[highlight];
    if (BURMESE_LETTER.test(chosen)) return insert(chosen, true);
    return insert(`${justChoseBurmese ? ' ' : ''}${chosen} `, false, chosen);
  }

  return {
    view,
    setInput,
    move(delta) {
      highlight = Math.min(Math.max(highlight + delta, 0), Math.max(candidates.length - 1, 0));
      return view();
    },
    space,
    pick(index) {
      return index < candidates.length ? insert(candidates[index], true) : view();
    },
    punctuate(mark) {
      const text = input.trim() !== '' ? input + mark : justChoseBurmese ? BURMESE_MARKS[mark] : mark;
      return insert(text, false, '');
    },
    keepTyped() {
      return insert(input);
    },
    typeLiteral(text) {
      return insert(text, false, previous);
    },
    clearOutput() {
      output = '';
      previous = '';
      return view();
    }
  };
}
