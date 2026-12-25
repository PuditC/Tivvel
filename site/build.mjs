import { cp, mkdir, readFile, readdir, rm, stat, writeFile } from 'node:fs/promises';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const site = dirname(fileURLToPath(import.meta.url));
const project = dirname(site);
const pet = join(site, 'pet');
const upstream = join(project, 'pet');
const dist = join(site, 'dist');

const origin = 'https://tivvel.crafnia.com';
const repository = 'https://github.com/PuditC/Tivvel';
const downloadUrl = repository + '/releases/latest/download/Tivvel.dmg';
const locales = {
  en: 'en_US', de: 'de_DE', es: 'es_ES', fr: 'fr_FR', hi: 'hi_IN', id: 'id_ID',
  it: 'it_IT', ja: 'ja_JP', ko: 'ko_KR', ms: 'ms_MY', nl: 'nl_NL', pl: 'pl_PL',
  pt: 'pt_BR', ru: 'ru_RU', sv: 'sv_SE', th: 'th_TH', tr: 'tr_TR', vi: 'vi_VN',
  'zh-Hans': 'zh_CN', 'zh-Hant': 'zh_TW'
};
const pages = [];
for (const [lang, ogLocale] of Object.entries(locales)) {
  const folder = lang === 'en' ? '' : lang === 'zh-Hans' ? 'zh' : lang;
  const path = folder ? '/' + folder + '/' : '/';
  const file = join(site, 'i18n', (folder || 'en') + '.json');
  const strings = JSON.parse(await readFile(file, 'utf8'));
  pages.push({ lang, ogLocale, folder, path, file, strings, url: origin + path });
}
const english = pages[0].strings;
const template = await readFile(join(site, 'index.html'), 'utf8');
const events = ['SessionStart', 'SessionEnd', 'UserPromptSubmit', 'PreToolUse', 'PostToolUse', 'Notification', 'PermissionRequest', 'Stop'];
const markup = {
  strong: '<strong>', '/strong': '</strong>',
  settings: '<code>~/.claude/settings.json</code>', hook: '<code>http://127.0.0.1:47900/hook</code>',
  backup: '<code>settings.json.bak-tivvel-&lt;timestamp&gt;</code>',
  outfit: '<a href="' + repository + '/blob/HEAD/pet/outfits/OUTFIT-API.md">', '/outfit': '</a>',
  privacy: '<a href="#privacy">', '/privacy': '</a>', maker: '<a href="https://crafnia.com">', '/maker': '</a>',
  mit: '<a href="/LICENSE.txt">', '/mit': '</a>', three: '<a href="/pet/vendor/LICENSE">', '/three': '</a>'
};
function escapeHtml(value) {
  return value.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;').replaceAll('"', '&quot;');
}
const keys = Object.keys(english).sort().join('\n');
const markers = s => (s.match(/\[\/?\w+\]/g) || []).join(' ');
for (const { lang, strings } of pages) {
  if (Object.keys(strings).sort().join('\n') !== keys) throw Error(lang + ': catalog keys differ from English');
  for (const [key, value] of Object.entries(strings)) {
    if (typeof value !== 'string' || !value.trim() || markers(value) !== markers(english[key])) {
      throw Error(lang + ': invalid translation for ' + key);
    }
    for (const name of ['Tivvel', 'Claude Code', 'Crafnia', 'GitHub', 'macOS', 'Buy Me a Coffee']) {
      if (english[key].includes(name) && !value.includes(name)) throw Error(lang + ': missing ' + name + ' in ' + key);
    }
  }
}
const alternates = [...pages, { lang: 'x-default', url: pages[0].url }]
  .map(p => '<link rel="alternate" hreflang="' + p.lang + '" href="' + p.url + '">').join('\n  ');
function render(page) {
  const { lang, strings, url, ogLocale } = page;
  const translated = Object.fromEntries(Object.entries(strings).map(([key, value]) => {
    const rich = escapeHtml(value).replace(/\[(\/?\w+)\]/g, (_, tag) => {
      if (!Object.hasOwn(markup, tag)) throw Error('Unknown translation marker ' + tag);
      return markup[tag];
    });
    const heading = ['signals.heading', 'desk.heading', 'story.heading', 'faq.heading'].includes(key);
    return [key, heading ? rich.replace(/([.。।])$/, '<span class="period">$1</span>') : rich];
  }));
  const languageLinks = pages.map(p => {
    const current = p.lang === lang ? ' aria-current="page"' : '';
    return '<li><a href="' + p.path + '" lang="' + p.lang + '" hreflang="' + p.lang + '"' + current + '>' +
      escapeHtml(p.strings['language.name']) + '</a></li>';
  }).join('\n            ');
  // The English social card contains a headline. Other languages use the text-free portrait.
  const englishCard = lang === 'en';
  const socialImage = origin + (englishCard ? '/og-image.png' : '/assets/reel-study.png');
  const schema = {
    '@context': 'https://schema.org', '@type': 'SoftwareApplication', '@id': origin + '/#app',
    name: strings['brand.product'], url, description: strings['meta.description'],
    applicationCategory: 'DeveloperApplication', operatingSystem: 'macOS',
    softwareRequirements: strings['hero.requires'] + ' · Claude Code', downloadUrl,
    license: 'https://opensource.org/license/mit/', isAccessibleForFree: true,
    offers: { '@type': 'Offer', price: '0', priceCurrency: 'USD' },
    author: { '@type': 'Person', name: 'Pudit Chokmeesuk', alternateName: 'Oam' },
    sameAs: repository, image: socialImage
  };
  const values = {
    ...translated, assetBase: page.folder ? '..' : '.', locale: lang, ogLocale, alternates, canonical: url, languageLinks, downloadUrl,
    twitterCard: englishCard ? 'summary_large_image' : 'summary',
    socialImage, socialWidth: englishCard ? 1200 : 375, socialHeight: englishCard ? 630 : 341,
    schema: JSON.stringify(schema, null, 2).replaceAll('<', '\\u003c'),
    events: new Intl.ListFormat(lang, { type: 'conjunction' }).format(events.map(e => '<code>' + e + '</code>')),
    first: (1).toLocaleString(lang), total: (5).toLocaleString(lang)
  };
  return template.replace(/\{\{([\w.]+)\}\}/g, (_, key) => {
    if (!Object.hasOwn(values, key)) throw Error('Unknown template key ' + key);
    return values[key];
  });
}

const commonInputs = ['index.html', 'build.mjs', 'styles.css', 'dark.css', 'language-menu.js', 'site.js'];
const commonDates = await Promise.all(commonInputs.map(async file => (await stat(join(site, file))).mtimeMs));
for (const page of pages) {
  page.html = render(page);
  page.lastmod = new Date(Math.max(...commonDates, (await stat(page.file)).mtimeMs)).toISOString().slice(0, 10);
}

await rm(pet, { recursive: true, force: true });
await mkdir(join(pet, 'outfits'), { recursive: true });
await cp(join(upstream, 'pet.html'), join(pet, 'pet.html'));
await cp(join(upstream, 'vendor'), join(pet, 'vendor'), { recursive: true });
for (const file of await readdir(join(upstream, 'outfits'), { withFileTypes: true })) {
  if (file.isFile() && file.name.endsWith('.js')) {
    await cp(join(upstream, 'outfits', file.name), join(pet, 'outfits', file.name));
  }
}
await cp(join(project, 'LICENSE'), join(site, 'LICENSE.txt'));
await rm(dist, { recursive: true, force: true });
await mkdir(dist);
for (const name of ['styles.css', 'dark.css', 'site.js', 'language-menu.js', 'assets', 'pet', 'og-image.png', 'robots.txt', 'LICENSE.txt']) {
  await cp(join(site, name), join(dist, name), { recursive: true });
}
for (const { html, folder } of pages) {
  await mkdir(join(dist, folder), { recursive: true });
  await writeFile(join(dist, folder, 'index.html'), html);
}
const sitemap = ['<?xml version="1.0" encoding="UTF-8"?>', '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">',
  ...pages.map(p => '  <url><loc>' + p.url + '</loc><lastmod>' + p.lastmod + '</lastmod></url>'), '</urlset>'];
await writeFile(join(dist, 'sitemap.xml'), sitemap.join('\n') + '\n');
const llms = [
  '# Tivvel', '', '> ' + english['meta.description'], '', english['hero.intro'], '',
  'Tivvel runs on macOS 14 or later. It receives Claude Code hook events on the loopback address and keeps session status in memory. The app and character are available under the MIT license.',
  '', '## Resources', '- [Download Tivvel for Mac](' + downloadUrl + ')', '- [Source code](' + repository + ')',
  '', '## Website languages', ...pages.map(p => '- [' + p.strings['language.name'] + '](' + p.url + ')'), ''
];
await writeFile(join(dist, 'llms.txt'), llms.join('\n'));
console.log('Built ' + pages.length + ' Tivvel language pages in site/dist/');
