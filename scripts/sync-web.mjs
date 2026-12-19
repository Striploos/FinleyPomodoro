// Copie l'app web (source unique, à la racine du dépôt) dans le dossier www/
// d'un projet Capacitor, avec capacitor.config.json et l'icône.
// Ne jamais modifier les copies : elles sont régénérées.
import { cpSync, existsSync, mkdirSync, rmSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const target = resolve(ROOT, process.argv[2] ?? '.');
const www = join(target, 'www');

const WEB_FILES = [
  'index.html',
  'i18n.js',
  'privacy.html',
  'install.html',
  'methode-pomodoro.html',
  'fonctionnalites.html',
  'a-propos.html',
  'tw.css',
  'shots',
  'robots.txt',
  'sitemap.xml',
  'manifest.webmanifest',
  'sw.js',
  'icons',
  'sfx'
];

rmSync(www, { recursive: true, force: true });
mkdirSync(www, { recursive: true });
for (const f of WEB_FILES) {
  const src = join(ROOT, f);
  if (!existsSync(src)) {
    if (f === 'index.html') throw new Error('index.html introuvable à la racine du dépôt.');
    continue;
  }
  cpSync(src, join(www, f), { recursive: true });
}

const cfg = join(ROOT, 'capacitor.config.json');
if (target !== ROOT && existsSync(cfg)) cpSync(cfg, join(target, 'capacitor.config.json'));

const icon = join(ROOT, 'assets', 'icon.png');
const iconDst = join(target, 'assets', 'icon.png');
if (existsSync(icon) && icon !== iconDst) {
  mkdirSync(dirname(iconDst), { recursive: true });
  cpSync(icon, iconDst);
}

console.log(`App web copiée dans ${www}`);
