import assert from 'node:assert/strict';
import { readFile, readdir, stat } from 'node:fs/promises';
import { dirname, join, posix, relative, resolve, sep } from 'node:path';
import { fileURLToPath } from 'node:url';

const dist = join(dirname(fileURLToPath(import.meta.url)), 'dist');
const origin = 'https://tivvel.crafnia.com';
const files = (await readdir(dist, { recursive: true, withFileTypes: true }))
  .filter(entry => entry.isFile())
  .map(entry => relative(dist, join(entry.parentPath ?? entry.path, entry.name)).split(sep).join('/'))
  .sort();
const html = new Map();
const issues = [];
let checked = 0;

async function check(value, source) {
  try {
    const url = new URL(value.replaceAll('&amp;', '&'), new URL(source, origin));
    if (url.origin !== origin) return;
    checked++;
    let path = decodeURIComponent(url.pathname.slice(1));
    if (!path || path.endsWith('/')) path += 'index.html';
    if (!files.includes(path) && files.includes(path + '.html')) path += '.html'; // Firebase clean URLs
    assert(files.includes(path), 'missing file');
    if (url.hash && html.has(path)) {
      assert(html.get(path).ids.has(decodeURIComponent(url.hash.slice(1))), 'missing fragment');
    }
  } catch (error) { issues.push(source + ' → ' + value + ' (' + error.message + ')'); }
}

for (const name of files.filter(f => f.endsWith('.html'))) {
  const text = await readFile(join(dist, name), 'utf8');
  const ids = [...text.matchAll(/\sid="([^"]+)"/g)].map(m => m[1]);
  assert.equal(new Set(ids).size, ids.length, 'Duplicate id in ' + name);
  html.set(name, { text, ids: new Set(ids) });
}
for (const [name, { text }] of html) {
  for (const m of text.matchAll(/\s(?:href|src|data-src)="([^"]+)"/gi)) await check(m[1], name);
  for (const m of text.matchAll(/<meta[^>]+content="(https?:[^"]+)"/gi)) await check(m[1], name);
  for (const m of text.matchAll(/<script type="application\/ld\+json">([\s\S]+?)<\/script>/g)) {
    const data = JSON.parse(m[1]);
    for (const url of m[1].matchAll(/"(https?:[^"]+)"/g)) await check(url[1], name);
    assert.equal(data['@type'], 'SoftwareApplication');
  }
}

const petName = 'pet/pet.html';
const pet = html.get(petName).text;
const imports = JSON.parse(pet.match(/<script type="importmap">([^<]+)<\/script>/)[1]).imports;
for (const target of Object.values(imports)) {
  if (target.endsWith('/')) assert((await stat(resolve(dist, 'pet', target))).isDirectory());
  else await check(target, petName);
}
for (const name of [petName, ...files.filter(f => f.endsWith('.js'))]) {
  const text = await readFile(join(dist, name), 'utf8');
  for (const m of text.matchAll(/^import\s+(?:[\w*{},\s]+?\s+from\s+)?['"]([^'"]+)['"]/gm)) {
    const specifier = m[1];
    if (specifier.startsWith('.')) await check(specifier, name);
    else {
      const key = Object.keys(imports).find(k => k === specifier || (k.endsWith('/') && specifier.startsWith(k)));
      assert(key, 'Unmapped module ' + specifier);
      await check(imports[key] + specifier.slice(key.length), petName);
    }
  }
}
for (const name of files.filter(f => f.endsWith('.css'))) {
  const css = await readFile(join(dist, name), 'utf8');
  for (const m of css.matchAll(/url\(\s*['"]?([^)'"]+)['"]?\s*\)/g)) await check(m[1], name);
}
const sitemap = await readFile(join(dist, 'sitemap.xml'), 'utf8');
for (const name of ['sitemap.xml', 'robots.txt']) {
  const text = await readFile(join(dist, name), 'utf8');
  for (const m of text.matchAll(/https:\/\/tivvel\.crafnia\.com[^\s<]*/g)) await check(m[0], name);
}
const catalogFiles = await readdir(resolve(dist, '../i18n'));
const expected = new Map(catalogFiles.filter(name => name.endsWith('.json')).map(name => {
  const code = name.slice(0, -5);
  return [code === 'zh' ? 'zh-Hans' : code, origin + (code === 'en' ? '/' : '/' + code + '/')];
}));
const locations = [...sitemap.matchAll(/<url>\s*<loc>([^<]+)<\/loc>\s*<lastmod>(\d{4}-\d{2}-\d{2})<\/lastmod>\s*<\/url>/g)].map(m => m[1]);
assert.deepEqual(locations.sort(), [...expected.values()].sort(), 'sitemap language URLs and dates');
const llms = await readFile(join(dist, 'llms.txt'), 'utf8');
for (const match of llms.matchAll(/\]\(([^)]+)\)/g)) await check(match[1], 'llms.txt');
const download = 'https://github.com/PuditC/Tivvel/releases/latest/download/Tivvel.dmg';
const source = 'https://github.com/PuditC/Tivvel';
for (const [lang, url] of expected) {
  const { text } = html.get(new URL(url).pathname.slice(1) + 'index.html');
  assert(text.includes('<html lang="' + lang + '">') && !text.includes('{{'), 'unrendered template in ' + lang);
  assert(text.includes('<link rel="canonical" href="' + url + '">'), 'wrong canonical in ' + lang);
  const alternates = [...text.matchAll(/<link rel="alternate" hreflang="([^"]+)" href="([^"]+)">/g)].map(m => [m[1], m[2]]);
  assert.equal(alternates.length, expected.size + 1, 'alternate count in ' + lang);
  assert.deepEqual(new Map(alternates), new Map([...expected, ['x-default', origin + '/']]), 'alternate URLs in ' + lang);
  assert(text.includes('class="button primary" href="' + download + '"'), 'wrong download in ' + lang);
  assert(text.includes('class="button secondary" href="' + source + '"'), 'wrong source link in ' + lang);
  assert(llms.includes('](' + url + ')'), 'missing language in llms.txt: ' + lang);
}
// The character loads outfits by ID at runtime.
const upstream = resolve(dist, '../../pet/outfits');
for (const file of (await readdir(upstream)).filter(f => f.endsWith('.js'))) {
  await check(posix.join('outfits', file), petName);
}
if (issues.length) throw new Error(issues.join('\n'));
console.log('Verified ' + checked + ' local links, fragments, and asset references in ' + files.length + ' deployed files.');
