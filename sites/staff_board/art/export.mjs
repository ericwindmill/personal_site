// Writes the app's pictures. Run with `node export.mjs`, on a computer with Chrome.
import {execFileSync} from 'node:child_process';
import {mkdtempSync, mkdirSync, readFileSync, rmSync, writeFileSync} from 'node:fs';
import {tmpdir} from 'node:os';
import {join} from 'node:path';

const here = import.meta.dirname;
const chrome = process.env.CHROME ?? '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome';
const work = mkdtempSync(join(tmpdir(), 'art-'));
const scripts = ['art.js', 'boards.js', 'round2.js', 'app.js'].map((name) => readFileSync(join(here, name), 'utf8'));
const page = join(work, 'page.html');
writeFileSync(page, `<!doctype html><pre></pre><script>${scripts.join('\n')}
app().then((result) => document.querySelector('pre').textContent = btoa(unescape(encodeURIComponent(result))));</script>`);
const dom = execFileSync(chrome, [
  '--headless=new', `--user-data-dir=${join(work, 'profile')}`, '--virtual-time-budget=20000', '--dump-dom', `file://${page}`,
], {encoding: 'utf8', maxBuffer: 1e8, stdio: ['ignore', 'pipe', 'ignore']});
const {dart, ...pictures} = JSON.parse(Buffer.from(dom.match(/<pre>(.*?)<\/pre>/s)[1], 'base64').toString());
mkdirSync(join(here, '../assets'), {recursive: true});
mkdirSync(join(here, '../lib/look'), {recursive: true});
for (const [name, data] of Object.entries(pictures)) writeFileSync(join(here, '../assets', name), Buffer.from(data, 'base64'));
writeFileSync(join(here, '../lib/look/sheet.dart'), dart);
rmSync(work, {recursive: true, force: true});
