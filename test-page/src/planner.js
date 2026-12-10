const insert = text => ({ type: 'insert', text });
const replaceTyped = text => ({ type: 'replaceTyped', text });

export function planEdits(typedBefore, key, state) {
  if (typedBefore === '') {
    if (state.reopened) return [{ type: 'replaceBeforeCaret', count: state.reopened.length, text: state.composition }];
    if (state.composition) return [insert(state.composition)];
    if (state.committed) return [insert(state.committed)];
    return [];
  }
  if (key === 'Backspace') return [replaceTyped(state.composition)];
  if (state.composition) {
    if (state.composition.startsWith(typedBefore)) return [insert(state.composition.slice(typedBefore.length))];
    return [replaceTyped(state.composition)];
  }
  if (state.committed === '' || state.committed === typedBefore) return [];
  return [replaceTyped(state.committed)];
}

export function keyGoesToApp(edits, state) {
  return state.passThrough;
}
