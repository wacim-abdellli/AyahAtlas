import fs from 'node:fs';
import path from 'node:path';
import type { MindMapDocument, ValidationReport } from '@ayahatlas/shared-types';
import { StudioWorkspace } from '../components/StudioWorkspace';

export const dynamic = 'force-dynamic';

function readJsonSafe<T>(filePath: string): T | null {
  try {
    if (!fs.existsSync(filePath)) return null;
    return JSON.parse(fs.readFileSync(filePath, 'utf8')) as T;
  } catch {
    return null;
  }
}

export default function StudioHomePage() {
  const genDir = path.resolve(process.cwd(), '..', '..', 'data', 'generated');
  const map79 = readJsonSafe<MindMapDocument>(path.join(genDir, 'map-surah-79.json'));
  const map78 = readJsonSafe<MindMapDocument>(path.join(genDir, 'map-surah-78.json'));
  const reports = readJsonSafe<Record<string, ValidationReport>>(
    path.join(genDir, 'pilot-validation-reports.json')
  );

  const maps = [map79, map78].filter((m): m is MindMapDocument => m !== null);

  if (maps.length === 0) {
    return (
      <main style={{ padding: 48, textAlign: 'center', fontFamily: 'var(--font-ui)' }}>
        <h1 style={{ fontSize: 24, marginBottom: 12 }}>أطلس الآيات — استوديو المحتوى</h1>
        <p style={{ color: '#4E5B56' }}>
          لم يتم العثور على حزم السور المحلية بعد. شغّل <code>pnpm import:quran</code> ثم{' '}
          <code>pnpm build:pilots</code> لتوليد خرائط سورة النازعات والنبأ الموثقة.
        </p>
      </main>
    );
  }

  return <StudioWorkspace maps={maps} reports={reports ?? {}} />;
}
