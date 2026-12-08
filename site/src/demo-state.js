const PICK_KEYS = ['1', '2', '3', '4', '5'];
const ENDS_WITH_LETTER = /[A-Za-z]$/;
const BURMESE_MARKS = { '.': '။', ',': '၊' };
const BURMESE_LETTER = /[က-႟]/;
const HISTORY_WORDS = 3;

export function pickIndexFor(key, input, candidateCount = PICK_KEYS.length) {
  const index = PICK_KEYS.indexOf(key);
  return index >= 0 && index < candidateCount && ENDS_WITH_LETTER.test(input) ? index : -1;
}

export function createDemoState(engine) {
  let output = '';
  let input = '';
  let candidates = [];
  let highlight = 0;
  let justChoseBurmese = false;
  let history = [];
  let finished = null;
  let finishedBeforeWord = null;

  const view = () => ({ output, input, candidates: [...candidates], highlight });

  function setInput(text) {
    input = text;
    candidates = text.trim() === '' ? [] : engine.convert(text, { history }).map(candidate => candidate.text);
    highlight = 0;
    return view();
  }

  function editInput(text) {
    if (input === '' && text !== '') {
      finishedBeforeWord = finished;
      finished = null;
    } else if (input !== '' && text === '') {
      finished = finishedBeforeWord;
    }
    return setInput(text);
  }

  function finishWord(word, { prefix = '', trailing = '', chosen = false } = {}) {
    const typed = input.trim();
    finished = { typed, text: word, trailing, history, before: finishedBeforeWord };
    output += prefix + word + trailing;
    justChoseBurmese = chosen;
    history = [...history, { typed, chosen: word }].slice(-HISTORY_WORDS);
    return setInput('');
  }

  function addText(text) {
    output += text;
    if (finished) finished = { ...finished, trailing: finished.trailing + text };
    return setInput('');
  }

  function spacePrefix() {
    return BURMESE_LETTER.test(output.slice(-1)) ? ' ' : '';
  }

  function deletesTrailingFirst() {
    return finished.trailing.length > 1 || (finished.trailing !== '' && BURMESE_LETTER.test(finished.text));
  }

  function space() {
    if (input.trim() === '') {
      justChoseBurmese = false;
      return addText(' ');
    }
    const chosen = candidates.length === 0 ? input.trim() : candidates[highlight];
    if (BURMESE_LETTER.test(chosen)) return finishWord(chosen, { chosen: true });
    return finishWord(chosen, { prefix: spacePrefix(), trailing: ' ' });
  }

  function backspace() {
    if (!finished) {
      output = output.slice(0, -1);
      return view();
    }
    if (deletesTrailingFirst()) {
      output = output.slice(0, -1);
      finished = { ...finished, trailing: finished.trailing.slice(0, -1) };
      return view();
    }
    output = output.slice(0, -(finished.text.length + finished.trailing.length));
    history = finished.history;
    const typed = finished.typed;
    finishedBeforeWord = finished.before;
    finished = null;
    justChoseBurmese = false;
    return setInput(typed);
  }

  return {
    view,
    setInput,
    editInput,
    move(delta) {
      highlight = Math.min(Math.max(highlight + delta, 0), Math.max(candidates.length - 1, 0));
      return view();
    },
    space,
    backspace,
    pick(index) {
      return index < candidates.length ? finishWord(candidates[index], { chosen: true }) : view();
    },
    punctuate(mark) {
      if (input.trim() !== '') {
        const result = finishWord(input.trim(), { prefix: spacePrefix(), trailing: mark });
        history = [];
        return result;
      }
      const text = justChoseBurmese ? BURMESE_MARKS[mark] : mark;
      justChoseBurmese = false;
      history = [];
      return addText(text);
    },
    keepTyped() {
      return finishWord(input.trim(), { prefix: spacePrefix() });
    },
    typeLiteral(text) {
      justChoseBurmese = false;
      return addText(text);
    },
    clearOutput() {
      output = '';
      history = [];
      finished = null;
      return view();
    }
  };
}
