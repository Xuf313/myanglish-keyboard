import { createComposer } from '../../test-page/src/composer.js';
import { planEdits, keyGoesToApp } from '../../test-page/src/planner.js';

const PASS_THROUGH = { edits: [], keyToApp: true, composition: '', candidates: [], highlight: 0 };

export function createSessions(engine) {
  const composers = new Map();

  function composerFor(session) {
    if (!composers.has(session)) composers.set(session, createComposer(engine));
    return composers.get(session);
  }

  function respond(typedBefore, key, state) {
    const edits = planEdits(typedBefore, key, state);
    return {
      edits,
      keyToApp: keyGoesToApp(edits, state),
      composition: state.composition,
      candidates: state.candidates,
      highlight: state.highlight
    };
  }

  function handleKey(composer, key, before) {
    const typedBefore = composer.typed();
    if (typedBefore === '') {
      if (typeof before === 'string') composer.noteTextBeforeCursor(before.slice(-1));
      const reopenText = composer.reopenText();
      if (key === 'Backspace' && reopenText !== null && !(typeof before === 'string' && before.endsWith(reopenText))) composer.forgetFinishedWord();
    }
    return respond(typedBefore, key, composer.handleKey(key));
  }

  function answer(request) {
    const composer = composerFor(String(request.session));
    switch (request.op) {
      case 'key':
        return handleKey(composer, String(request.key), typeof request.before === 'string' ? request.before : undefined);
      case 'pick':
        return respond(composer.typed(), 'Pick', composer.pick(Number(request.index)));
      case 'end': {
        const state = composer.flush();
        composer.forgetFinishedWord();
        return { ...respond('', 'End', { ...state, committed: '' }), keyToApp: false };
      }
      case 'close':
        composers.delete(String(request.session));
        return { ...PASS_THROUGH, keyToApp: false };
      default:
        throw new Error(`unknown op ${request.op}`);
    }
  }

  return {
    request(json) {
      try {
        return JSON.stringify(answer(JSON.parse(json)));
      } catch (error) {
        return JSON.stringify({ ...PASS_THROUGH, error: String(error.message ?? error) });
      }
    }
  };
}
