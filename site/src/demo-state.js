const PICK_KEYS = ['1', '2', '3', '4', '5'];
const ENDS_WITH_LETTER = /[A-Za-z]$/;
const BURMESE_MARKS = { '.': '။', ',': '၊' };

export function pickIndexFor(key, input) {
  return PICK_KEYS.includes(key) && ENDS_WITH_LETTER.test(input) ? PICK_KEYS.indexOf(key) : -1;
}

export function createDemoState(engine) {
  let output = '';
  let input = '';
  let candidates = [];
  let highlight = 0;

  const view = () => ({ output, input, candidates: [...candidates], highlight });

  function setInput(text) {
    input = text;
    candidates = text.trim() === '' ? [] : engine.convert(text).map(candidate => candidate.text);
    highlight = 0;
    return view();
  }

  function insert(text) {
    output += text;
    return setInput('');
  }

  return {
    view,
    setInput,
    move(delta) {
      highlight = Math.min(Math.max(highlight + delta, 0), Math.max(candidates.length - 1, 0));
      return view();
    },
    pick(index) {
      return index < candidates.length ? insert(candidates[index]) : view();
    },
    punctuate(mark) {
      return insert((candidates[highlight] ?? input) + BURMESE_MARKS[mark]);
    },
    keepTyped() {
      return insert(input);
    },
    typeLiteral(text) {
      return insert(text);
    },
    clearOutput() {
      output = '';
      return view();
    }
  };
}
