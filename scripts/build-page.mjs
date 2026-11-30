import { readFileSync, writeFileSync } from 'node:fs';
import { parseTsv } from '../engine/src/tsv.js';

const root = new URL('../', import.meta.url);
const read = relativePath => readFileSync(new URL(relativePath, root), 'utf8');
const toInlineJson = value => JSON.stringify(value).replace(/</g, '\\u003c');

const testSet = parseTsv(read('data/test-set.tsv')).map(([input, expected]) => ({ input, expected }));
const html = read('test-page/index.template.html')
  .replace('/*TEST_SET*/', () => toInlineJson(testSet))
  .replace('/*PAGE_SCRIPT*/', () => read('dist/page.js').replace(/<\/script/gi, '<\\/script'));
writeFileSync(new URL('dist/test-page.html', root), html);
console.log(`wrote dist/test-page.html (${Math.round(html.length / 1024)} KB, ${testSet.length} test sentences)`);
