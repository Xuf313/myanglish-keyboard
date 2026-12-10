import { build } from 'esbuild';
import { copyFileSync, cpSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';

const outputDirectory = 'dist/site';
mkdirSync(outputDirectory, { recursive: true });
await build({ entryPoints: ['site/src/site.js'], bundle: true, format: 'iife', target: 'es2020', minify: true, outfile: `${outputDirectory}/site.js`, logLevel: 'warning' });
copyFileSync('dist/data.json', `${outputDirectory}/data.json`);
cpSync('site/icons', `${outputDirectory}/icons`, { recursive: true });
const page = readFileSync('site/index.html', 'utf8');
writeFileSync(`${outputDirectory}/artifact.html`, page);
writeFileSync(`${outputDirectory}/index.html`, `<!doctype html>\n<html lang="en">\n<head>\n<meta charset="utf-8">\n<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">\n</head>\n<body>\n${page}\n</body>\n</html>\n`);
console.log(`wrote ${outputDirectory}/ (index.html, artifact.html, site.js, data.json, icons)`);
