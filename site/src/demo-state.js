const PICK_KEYS = ['1', '2', '3', '4', '5'];
const ENDS_WITH_LETTER = /[A-Za-z]$/;
const BURMESE_MARKS = { '.': '။', ',': '၊' };
const BURMESE_LETTER = /[\u1000-\u109F]/;
const HISTORY_WORDS = 3;

export function pickIndexFor(key, input) {
  return PICK_KEYS.includes(key) && ENDS_WITH_LETTER.test(input) ? PICK_KEYS.indexOf(key) : -1;
}

export function createDemoState(engine) {
  let output = '';
  let input = '';
  let candidates = [];
  let highlight = 0;
  let justChoseBurmese = false;
  let history = [];

  const view = () => ({ output, input, candidates: [...candidates], highlight });

  function setInput(text) {
    input = text;
    candidates = text.trim() === '' ? [] : engine.convert(text, { history }).map(candidate => candidate.text);
    highlight = 0;
    return view();
  }

  function insert(text, chosen = false, word = text) {
    output += text;
    justChoseBurmese = chosen;
    history = word === null ? [] : [...history, { typed: input.trim(), chosen: word.trim() }].slice(-HISTORY_WORDS);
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
    return insert(`${spacedAfterBurmese(chosen)} `, false, chosen);
  }

  function spacedAfterBurmese(text) {
    return justChoseBurmese ? ` ${text}` : text;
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
      const text = input.trim() !== '' ? spacedAfterBurmese(input) + mark : justChoseBurmese ? BURMESE_MARKS[mark] : mark;
      return insert(text, false, null);
    },
    keepTyped() {
      return insert(spacedAfterBurmese(input), false, input);
    },
    typeLiteral(text) {
      output += text;
      justChoseBurmese = false;
      return setInput('');
    },
    clearOutput() {
      output = '';
      history = [];
      return view();
    }
  };
}
