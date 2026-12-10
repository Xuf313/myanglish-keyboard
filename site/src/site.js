import { createEngine } from '../../engine/src/index.js';
import { createDemoState, pickIndexFor } from './demo-state.js';

const field = document.getElementById('demo-input');
const output = document.getElementById('demo-output');
const list = document.getElementById('demo-candidates');
const status = document.getElementById('demo-status');
const clearButton = document.getElementById('demo-clear');
let demo = null;

function candidateItem(text, index, highlight) {
  const item = document.createElement('li');
  const button = document.createElement('button');
  button.type = 'button';
  button.className = index === highlight ? 'candidate is-highlighted' : 'candidate';
  const number = document.createElement('span');
  number.className = 'number';
  number.textContent = String(index + 1);
  const label = document.createElement('span');
  label.className = 'text';
  label.textContent = text;
  button.append(number, label);
  button.addEventListener('mousedown', event => event.preventDefault());
  button.addEventListener('click', () => {
    render(demo.pick(index));
    field.focus();
  });
  item.append(button);
  return item;
}

function render(view) {
  output.textContent = view.output;
  output.dataset.empty = view.output === '' ? 'true' : 'false';
  list.replaceChildren(...view.candidates.map((text, index) => candidateItem(text, index, view.highlight)));
  if (field.value !== view.input) field.value = view.input;
}

field.addEventListener('input', () => {
  if (!demo) return;
  if (field.value.trim() === '' && field.value !== '') {
    render(demo.typeLiteral(field.value));
    return;
  }
  if (/\s$/.test(field.value)) {
    const word = field.value.trim();
    if (demo.view().input !== word) demo.editInput(word);
    render(demo.space());
    return;
  }
  render(demo.editInput(field.value));
});

field.addEventListener('keydown', event => {
  if (!demo || event.isComposing || event.metaKey || event.ctrlKey) return;
  if (event.altKey) {
    const digit = /^Digit([0-9])$/.exec(event.code);
    if (digit) {
      event.preventDefault();
      render(demo.setInput(field.value + digit[1]));
    }
    return;
  }
  const pickIndex = pickIndexFor(event.key, field.value, demo.view().candidates.length);
  if (pickIndex >= 0) {
    event.preventDefault();
    render(demo.pick(pickIndex));
    return;
  }
  if (event.key === '.' || event.key === ',') {
    event.preventDefault();
    render(demo.punctuate(event.key));
    return;
  }
  if (field.value === '' && event.key === 'Backspace') {
    event.preventDefault();
    render(demo.backspace());
    return;
  }
  if (field.value.trim() === '') return;
  const actions = {
    Enter: () => demo.keepTyped(),
    CapsLock: () => demo.keepTyped(),
    ArrowRight: () => demo.move(1),
    ArrowDown: () => demo.move(1),
    ArrowLeft: () => demo.move(-1),
    ArrowUp: () => demo.move(-1)
  };
  const action = actions[event.key];
  if (!action) return;
  event.preventDefault();
  render(action());
});

clearButton.addEventListener('click', () => {
  if (demo) render(demo.clearOutput());
  field.focus();
});

for (const button of document.querySelectorAll('[data-copy]')) {
  button.addEventListener('click', async () => {
    const source = document.getElementById(button.dataset.copy);
    try {
      await navigator.clipboard.writeText(source.textContent);
      button.textContent = 'Copied';
    } catch {
      const range = document.createRange();
      range.selectNodeContents(source);
      const selection = window.getSelection();
      selection.removeAllRanges();
      selection.addRange(range);
      button.textContent = 'Selected';
    }
    setTimeout(() => { button.textContent = 'Copy'; }, 1600);
  });
}

fetch('data.json')
  .then(response => {
    if (!response.ok) throw new Error(`HTTP ${response.status}`);
    return response.json();
  })
  .then(data => {
    demo = createDemoState(createEngine(data));
    field.disabled = false;
    status.hidden = true;
    render(demo.setInput(field.value));
  })
  .catch(() => {
    status.textContent = 'The demo could not load its dictionary. Reload the page to try again.';
  });
