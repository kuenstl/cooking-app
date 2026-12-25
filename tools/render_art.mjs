// Renders art_source/*.svg to art/*.png. Only needed when the placeholder SVGs change.
// Usage: node tools/render_art.mjs [name ...]      (needs Playwright with Chromium)
// Names are required once drawings were replaced, so that no scan gets overwritten by accident.
import { createRequire } from 'node:module';
import { existsSync, readdirSync, readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const { chromium } = createRequire(import.meta.url)('playwright');
const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const wanted = process.argv.slice(2);
const names = readdirSync(join(root, 'art_source')).filter((f) => f.endsWith('.svg')).map((f) => f.slice(0, -4));
const browser = await chromium.launch();
const page = await browser.newPage();
for (const name of names) {
	const target = join(root, 'art', `${name}.png`);
	if (wanted.length ? !wanted.includes(name) : existsSync(target)) continue;
	const svg = readFileSync(join(root, 'art_source', `${name}.svg`), 'utf8');
	const [, w, h] = svg.match(/width="(\d+)" height="(\d+)"/).map(Number);
	await page.setViewportSize({ width: w, height: h });
	await page.setContent(`<style>*{margin:0}svg{display:block}</style>${svg}`);
	await page.screenshot({ path: target, omitBackground: true });
	console.log(name);
}
await browser.close();
