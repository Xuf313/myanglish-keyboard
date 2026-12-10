import { build } from 'esbuild';

const shared = { bundle: true, format: 'iife', target: 'es2020', logLevel: 'warning' };
await build({ ...shared, entryPoints: ['engine/src/index.js'], globalName: 'MyanglishEngine', outfile: 'dist/myanglish-engine.js' });
await build({ ...shared, entryPoints: ['test-page/src/page.js'], outfile: 'dist/page.js', minify: true });
await build({ ...shared, entryPoints: ['windows/js/windows-entry.js'], globalName: 'MyanglishWindows', outfile: 'dist/myanglish-windows.js' });
console.log('bundled dist/myanglish-engine.js, dist/page.js and dist/myanglish-windows.js');
