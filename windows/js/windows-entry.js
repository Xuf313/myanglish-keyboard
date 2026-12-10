import { createEngine } from '../../engine/src/index.js';
import { createSessions } from './session.js';

let engine = null;
let sessions = null;

export function start(dataText, isEnglishWord) {
  engine = createEngine(JSON.parse(dataText), { isEnglishWord });
  sessions = createSessions(engine);
}

export function request(json) {
  return sessions.request(json);
}

export function convert(text) {
  return JSON.stringify(engine.convert(text).map(candidate => candidate.text));
}
