import fs from 'node:fs';
import path from 'node:path';
import { NextResponse } from 'next/server';

export const dynamic = 'force-dynamic';

/**
 * Local Read-Only Canonical Verse API (serves strictly from gitignored `data/generated/`).
 * Never exposes write operations (CD-06).
 */
export async function GET(
  _req: Request,
  context: { params: Promise<{ editionId: string; surah: string }> }
) {
  const { editionId, surah } = await context.params;
  const surahNum = Number(surah);
  if (!Number.isInteger(surahNum) || surahNum < 1 || surahNum > 114) {
    return NextResponse.json({ error: { code: 'INVALID_SURAH' } }, { status: 400 });
  }

  const bundlePath = path.resolve(
    process.cwd(),
    '..',
    '..',
    'data',
    'generated',
    'pilot-canonical-bundle.json'
  );
  if (!fs.existsSync(bundlePath)) {
    return NextResponse.json(
      { error: { code: 'CANONICAL_BUNDLE_MISSING', message: 'Run pnpm import:quran first.' } },
      { status: 404 }
    );
  }

  const bundle = JSON.parse(fs.readFileSync(bundlePath, 'utf8'));
  const ed = bundle.editions?.[editionId];
  if (!ed) {
    return NextResponse.json(
      { error: { code: 'EDITION_NOT_FOUND', message: `Unknown edition ${editionId}` } },
      { status: 404 }
    );
  }

  const verses = ed.surahs?.[String(surahNum)];
  if (!verses) {
    return NextResponse.json(
      { error: { code: 'SURAH_NOT_IMPORTED', message: `Surah ${surahNum} not in pilot bundle.` } },
      { status: 404 }
    );
  }

  return NextResponse.json(
    {
      edition_id: editionId,
      surah_number: surahNum,
      verse_count: verses.length,
      sha256_bundle_hash: ed.sha256_bundle_hash,
      verses,
    },
    {
      headers: {
        'Access-Control-Allow-Origin': '*',
        'Cache-Control': 'public, max-age=3600',
      },
    }
  );
}
