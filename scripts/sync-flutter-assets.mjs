import fs from 'node:fs';
import path from 'node:path';

/**
 * Copies verified local KFGQPC canonical JSON + unaltered fonts from gitignored `/data/`
 * into gitignored `apps/mobile_flutter/assets/` so the Flutter app runs 100% OFFLINE
 * on real Android/iOS hardware without needing a laptop server or committing raw Quran assets to Git!
 */
const ROOT = process.cwd();
const destData = path.join(ROOT, 'apps', 'mobile_flutter', 'assets', 'data');
const destFonts = path.join(ROOT, 'apps', 'mobile_flutter', 'assets', 'fonts');

fs.mkdirSync(destData, { recursive: true });
fs.mkdirSync(destFonts, { recursive: true });

const copies = [
  [
    path.join(ROOT, 'data', 'generated', 'pilot-canonical-bundle.json'),
    path.join(destData, 'pilot-canonical-bundle.json'),
  ],
  [
    path.join(ROOT, 'data', 'raw', 'hafs.18.ttf'),
    path.join(destFonts, 'hafs.18.ttf'),
  ],
  [
    path.join(ROOT, 'data', 'raw', 'warsh.10.ttf'),
    path.join(destFonts, 'warsh.10.ttf'),
  ],
];

for (const [src, dst] of copies) {
  if (!fs.existsSync(src)) {
    throw new Error(`Missing source file: ${src}. Run "pnpm import:quran" first.`);
  }
  fs.copyFileSync(src, dst);
  const sz = fs.statSync(dst).size;
  console.log(`Synced ${path.basename(dst)} (${sz} bytes)`);
}
console.log('Flutter offline KFGQPC assets ready!');
