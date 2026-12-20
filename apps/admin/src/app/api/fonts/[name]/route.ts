import fs from 'node:fs';
import path from 'node:path';
import { NextResponse } from 'next/server';

export const dynamic = 'force-dynamic';

const FONT_FILES: Record<string, string> = {
  hafs: 'hafs.18.ttf',
  warsh: 'warsh.10.ttf',
};

/**
 * Local Read-Only Font Endpoint (serves unaltered KFGQPC `.ttf` from gitignored `data/raw/`).
 */
export async function GET(
  _req: Request,
  context: { params: Promise<{ name: string }> }
) {
  const { name } = await context.params;
  const filename = FONT_FILES[name];
  if (!filename) {
    return NextResponse.json({ error: { code: 'FONT_NOT_FOUND' } }, { status: 404 });
  }
  const fontPath = path.resolve(process.cwd(), '..', '..', 'data', 'raw', filename);
  if (!fs.existsSync(fontPath)) {
    return NextResponse.json({ error: { code: 'FONT_FILE_MISSING' } }, { status: 404 });
  }
  const buf = fs.readFileSync(fontPath);
  return new NextResponse(buf, {
    headers: {
      'Content-Type': 'font/ttf',
      'Access-Control-Allow-Origin': '*',
      'Cache-Control': 'public, max-age=86400',
    },
  });
}
