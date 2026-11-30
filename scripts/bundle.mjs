import { build } from 'esbuild';

const shared = { bundle: true, format: 'iife', target: 'es2020', logLevel: 'warning' };
await build({ ...shared, entryPoints: ['engine/src/index.js'], globalName: 'MyanglishEngine', outfile: 'dist/myanglish-engine.js' });
await build({ ...shared, entryPoints: ['test-page/src/page.js'], outfile: 'dist/page.js', minify: true });
console.log('bundled dist/myanglish-engine.js and dist/page.js');
