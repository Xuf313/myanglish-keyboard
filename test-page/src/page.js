import { createEngine } from '../../engine/src/index.js';
import { createComposer } from './composer.js';

{
  const editor = document.getElementById('editor');
  const compositionView = document.getElementById('composition');
  const candidateList = document.getElementById('candidates');
  const statusLine = document.getElementById('status');
  const historyList = document.getElementById('history');
  const historyEmpty = document.getElementById('history-empty');
  const accuracyTopOne = document.getElementById('top-one');
  const accuracyTopFive = document.getElementById('top-five');
  const accuracyCount = document.getElementById('case-count');
  const failureList = document.getElementById('failures');
  const testSet = JSON.parse(document.getElementById('test-set').textContent);
  const history = [];
  let composer = null;
  let engine = null;
  let lastState = { composition: '', candidates: [], highlight: 0 };
  const dbPromise = window.claude?.use ? window.claude.use('db').catch(() => null) : Promise.resolve(null);

  function renderComposer(state) {
    compositionView.textContent = state.composition;
    compositionView.hidden = state.composition === '';
    candidateList.replaceChildren(...state.candidates.map((text, index) => {
      const item = document.createElement('li');
      item.className = index === state.highlight ? 'candidate active' : 'candidate';
      const number = document.createElement('span');
      number.className = 'num';
      number.textContent = String(index + 1);
      const word = document.createElement('span');
      word.className = 'my';
      word.textContent = text;
      item.append(number, word);
      item.addEventListener('mousedown', event => {
        event.preventDefault();
        handle(String(index + 1));
      });
      return item;
    }));
    candidateList.hidden = state.candidates.length === 0;
    document.getElementById('strip-hint').hidden = state.composition !== '';
  }

  function insertText(text) {
    editor.setRangeText(text, editor.selectionStart, editor.selectionEnd, 'end');
  }

  function handle(key) {
    const before = lastState;
    const state = composer.handleKey(key);
    if (state.committed) {
      insertText(state.committed);
      if (key !== 'Tab') addHistory(before.composition.trim(), state.committed.replace(/[။၊]$/, ''), before.candidates);
    }
    lastState = state;
    renderComposer(state);
    return state;
  }

  editor.addEventListener('keydown', event => {
    if (!composer || event.ctrlKey || event.metaKey || event.isComposing) return;
    const pickMatch = event.altKey && /^Digit([0-9])$/.exec(event.code);
    if (event.altKey && !pickMatch) return;
    const state = handle(pickMatch ? `Alt+${pickMatch[1]}` : event.key === 'CapsLock' ? 'LanguageToggle' : event.key);
    if (!state.passThrough) event.preventDefault();
  });

  function addHistory(input, output, candidates) {
    if (!input) return;
    history.unshift({ input, output, candidates, status: 'idle' });
    renderHistory();
  }

  function renderHistory() {
    historyEmpty.hidden = history.length > 0;
    historyList.replaceChildren(...history.slice(0, 20).map(renderEntry));
  }

  function renderEntry(entry) {
    const row = document.createElement('li');
    row.className = 'entry';
    const latin = document.createElement('span');
    latin.className = 'latin';
    latin.textContent = entry.input;
    const burmese = document.createElement('span');
    burmese.className = 'my out';
    burmese.textContent = entry.output;
    row.append(latin, burmese);
    if (entry.status === 'saved') {
      const saved = document.createElement('span');
      saved.className = 'saved';
      saved.textContent = 'Correction saved';
      row.append(saved);
      return row;
    }
    if (entry.status === 'idle') {
      const button = document.createElement('button');
      button.type = 'button';
      button.className = 'wrong';
      button.textContent = 'Wrong?';
      button.addEventListener('click', () => { entry.status = 'editing'; renderHistory(); });
      row.append(button);
      return row;
    }
    const form = document.createElement('form');
    form.className = 'fix';
    const label = document.createElement('label');
    label.textContent = 'Correct Burmese';
    const field = document.createElement('input');
    field.className = 'my';
    field.id = `fix-${history.indexOf(entry)}`;
    field.value = entry.candidates.find(text => text !== entry.output) ?? '';
    field.required = true;
    label.htmlFor = field.id;
    const picks = document.createElement('div');
    picks.className = 'picks';
    for (const text of entry.candidates.filter(text => text !== entry.output)) {
      const pick = document.createElement('button');
      pick.type = 'button';
      pick.className = 'pick my';
      pick.textContent = text;
      pick.addEventListener('click', () => { field.value = text; });
      picks.append(pick);
    }
    const save = document.createElement('button');
    save.type = 'submit';
    save.textContent = 'Save';
    const cancel = document.createElement('button');
    cancel.type = 'button';
    cancel.className = 'ghost';
    cancel.textContent = 'Cancel';
    cancel.addEventListener('click', () => { entry.status = 'idle'; renderHistory(); });
    const note = document.createElement('p');
    note.className = 'note';
    if (entry.status === 'error') note.textContent = entry.error;
    form.append(label, field, picks, save, cancel, note);
    form.addEventListener('submit', async event => {
      event.preventDefault();
      const expected = field.value.trim();
      if (!expected) return;
      save.disabled = true;
      const db = await dbPromise;
      if (!db) {
        entry.status = 'error';
        entry.error = 'Saving is not available in this view. Open the page on claude.ai while signed in.';
        renderHistory();
        return;
      }
      try {
        await db.collection('corrections').add({ input: entry.input, expected, gotTop: entry.output, createdAt: new Date().toISOString() });
        entry.status = 'saved';
      } catch (error) {
        entry.status = 'error';
        entry.error = `Could not save (${error?.code ?? 'error'}). Try again.`;
      }
      renderHistory();
    });
    row.append(form);
    return row;
  }

  function runAccuracy() {
    let topOne = 0;
    let topFive = 0;
    const failures = [];
    for (const { input, expected } of testSet) {
      const texts = engine.convert(input).map(candidate => candidate.text);
      if (texts[0] === expected) topOne++;
      if (texts.includes(expected)) topFive++;
      if (texts[0] !== expected) failures.push({ input, expected, got: texts[0] ?? '' });
    }
    const percent = hits => `${Math.round(100 * hits / Math.max(testSet.length, 1))}%`;
    accuracyTopOne.textContent = percent(topOne);
    accuracyTopFive.textContent = percent(topFive);
    accuracyCount.textContent = String(testSet.length);
    failureList.replaceChildren(...failures.map(failure => {
      const item = document.createElement('li');
      const input = document.createElement('span');
      input.className = 'latin';
      input.textContent = failure.input;
      const expected = document.createElement('span');
      expected.className = 'my';
      expected.textContent = `expected ${failure.expected}`;
      const got = document.createElement('span');
      got.className = 'my muted';
      got.textContent = `got ${failure.got}`;
      item.append(input, expected, got);
      return item;
    }));
    document.getElementById('no-failures').hidden = failures.length > 0;
  }

  fetch('data.json')
    .then(response => {
      if (!response.ok) throw new Error(String(response.status));
      return response.json();
    })
    .then(data => {
      engine = createEngine(data);
      composer = createComposer(engine);
      statusLine.textContent = 'Ready. Click the box and type Myanglish.';
      editor.disabled = false;
      editor.focus();
      runAccuracy();
    })
    .catch(() => {
      statusLine.textContent = 'The word list failed to load. Reload the page to try again.';
    });

  renderHistory();
}
