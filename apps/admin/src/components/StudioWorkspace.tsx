'use client';

import { useMemo, useState } from 'react';
import { getThemeTokens, type ThemeMode } from '@ayahatlas/design-system';
import { t, toArabicIndicDigits } from '@ayahatlas/domain';
import type {
  BreakpointKey,
  MindMapDocument,
  ValidationReport,
} from '@ayahatlas/shared-types';

const HAFS_ID = 'kfgqpc-hafs-kufi-v1';
const WARSH_ID = 'kfgqpc-warsh-madani2-v1';

interface Props {
  maps: MindMapDocument[];
  reports: Record<string, ValidationReport>;
}

export function StudioWorkspace({ maps, reports }: Props) {
  const [selectedSurah, setSelectedSurah] = useState<number>(maps[0]!.surah_number);
  const [editionId, setEditionId] = useState<string>(HAFS_ID);
  const [breakpoint, setBreakpoint] = useState<BreakpointKey>('compact_phone');
  const [themeMode, setThemeMode] = useState<ThemeMode>('light');
  const [activeTab, setActiveTab] = useState<'inspector' | 'validators' | 'gates'>('inspector');

  const doc = useMemo(
    () => maps.find((m) => m.surah_number === selectedSurah) ?? maps[0]!,
    [maps, selectedSurah]
  );

  const [selectedNodeId, setSelectedNodeId] = useState<string>(
    doc.nodes.find((n) => n.node_type === 'thematic_section')?.node_id ?? doc.nodes[0]!.node_id
  );

  const tokens = getThemeTokens(themeMode);
  const s = tokens.surfaces;
  const layout = doc.precomputed_layouts[breakpoint];
  const report = reports[String(doc.surah_number)];
  const selectedNode = doc.nodes.find((n) => n.node_id === selectedNodeId) ?? doc.nodes[0]!;
  const editionBinding = doc.edition_bindings.find((b) => b.edition_id === editionId);
  const passedCount = report?.checks.filter((c) => c.passed).length ?? 0;

  const connectedEdges = doc.edges.filter(
    (e) => e.from_node_id === selectedNode.node_id || e.to_node_id === selectedNode.node_id
  );

  const nodeById = new Map(doc.nodes.map((n) => [n.node_id, n]));

  const frameWidth = breakpoint === 'compact_phone' ? 360 : breakpoint === 'large_phone' ? 420 : '100%';

  return (
    <div
      style={{
        minHeight: '100vh',
        display: 'flex',
        flexDirection: 'column',
        background: s.bgCanvas,
        color: s.textPrimary,
      }}
    >
      {/* Top Governance Bar */}
      <header
        style={{
          display: 'flex',
          flexWrap: 'wrap',
          alignItems: 'center',
          justifyContent: 'space-between',
          gap: 12,
          padding: '12px 20px',
          background: s.bgSurface,
          borderBottom: `1px solid ${s.borderSubtle}`,
        }}
      >
        <div style={{ display: 'flex', alignItems: 'center', gap: 12 }}>
          <div
            style={{
              width: 34,
              height: 34,
              borderRadius: 10,
              background: s.brandPrimary,
              color: s.brandPrimaryText,
              display: 'grid',
              placeItems: 'center',
              fontWeight: 700,
              fontSize: 16,
            }}
          >
            أ
          </div>
          <div>
            <div style={{ fontWeight: 700, fontSize: 15 }}>{t('ar', 'app.name')} — استوديو المراجعة</div>
            <div style={{ fontSize: 12, color: s.textMuted }}>
              {doc.surah_name_ar} • الإصدار {doc.map_version} •{' '}
              <span style={{ color: s.brandAccent, fontWeight: 600 }}>
                {doc.status === 'beta_published' ? t('ar', 'badge.beta') : doc.status}
              </span>
            </div>
          </div>
        </div>

        <div style={{ display: 'flex', flexWrap: 'wrap', alignItems: 'center', gap: 8 }}>
          <select
            aria-label="اختيار السورة"
            value={selectedSurah}
            onChange={(e) => {
              const nextNum = Number(e.target.value);
              setSelectedSurah(nextNum);
              const nextDoc = maps.find((m) => m.surah_number === nextNum);
              const firstSec = nextDoc?.nodes.find((n) => n.node_type === 'thematic_section');
              if (firstSec) setSelectedNodeId(firstSec.node_id);
            }}
            style={pillStyle(s)}
          >
            {maps.map((m) => (
              <option key={m.surah_number} value={m.surah_number}>
                {m.surah_number}. {m.surah_name_ar}
              </option>
            ))}
          </select>

          <select
            aria-label="اختيار الرواية"
            value={editionId}
            onChange={(e) => setEditionId(e.target.value)}
            style={pillStyle(s)}
          >
            <option value={HAFS_ID}>حفص عن عاصم • الكوفي ({doc.edition_bindings.find((b) => b.edition_id === HAFS_ID)?.expected_verse_count} آية)</option>
            <option value={WARSH_ID}>ورش عن نافع • المدني الأخير ({doc.edition_bindings.find((b) => b.edition_id === WARSH_ID)?.expected_verse_count} آية)</option>
          </select>

          <select
            aria-label="مقاس الشاشة"
            value={breakpoint}
            onChange={(e) => setBreakpoint(e.target.value as BreakpointKey)}
            style={pillStyle(s)}
          >
            <option value="compact_phone">هاتف صغير 360dp</option>
            <option value="large_phone">هاتف كبير 420dp</option>
            <option value="tablet_desktop">جهاز لوحي / سطح مكتب</option>
          </select>

          <button
            onClick={() => setThemeMode((m) => (m === 'light' ? 'dark' : 'light'))}
            style={pillStyle(s)}
          >
            {themeMode === 'light' ? '🌙 داكن' : '☀️ فاتح'}
          </button>

          <span
            style={{
              padding: '6px 12px',
              borderRadius: 999,
              fontSize: 12,
              fontWeight: 600,
              background: passedCount === 14 ? tokens.thematic.theme_emerald_earth.fill : tokens.thematic.theme_terracotta.fill,
              color: passedCount === 14 ? tokens.thematic.theme_emerald_earth.text : tokens.thematic.theme_terracotta.text,
              border: `1px solid ${passedCount === 14 ? tokens.thematic.theme_emerald_earth.stroke : tokens.thematic.theme_terracotta.stroke}`,
            }}
          >
            {passedCount === 14 ? `✓ المدققات: ${passedCount}/14 ناجح` : `⚠ ${passedCount}/14`}
          </span>
        </div>
      </header>

      {/* Main 3-Pane Studio Workspace */}
      <div
        style={{
          flex: 1,
          display: 'grid',
          gridTemplateColumns: '280px 1fr 340px',
          minHeight: 0,
        }}
      >
        {/* Right/Start Pane: RTL Hierarchy Tree */}
        <aside
          style={{
            background: s.bgSurface,
            borderInlineEnd: `1px solid ${s.borderSubtle}`,
            padding: 16,
            overflowY: 'auto',
          }}
        >
          <div style={{ fontSize: 12, fontWeight: 700, color: s.textMuted, marginBottom: 12 }}>
            هيكل السورة ({toArabicIndicDigits(editionBinding?.expected_verse_count ?? 0)} آية)
          </div>
          <div style={{ display: 'flex', flexDirection: 'column', gap: 6 }}>
            {doc.nodes.map((node) => {
              const swatch = tokens.thematic[node.color_token];
              const range = node.edition_ranges[editionId];
              const active = node.node_id === selectedNode.node_id;
              const indent = node.node_type === 'theme' ? 0 : node.node_type === 'thematic_section' ? 8 : 20;
              return (
                <button
                  key={node.node_id}
                  onClick={() => setSelectedNodeId(node.node_id)}
                  style={{
                    textAlign: 'start',
                    padding: '10px 12px',
                    marginInlineStart: indent,
                    borderRadius: 12,
                    border: `1.5px solid ${active ? swatch.stroke : 'transparent'}`,
                    background: active ? swatch.fill : s.bgElevated,
                    color: s.textPrimary,
                    display: 'flex',
                    flexDirection: 'column',
                    gap: 4,
                  }}
                >
                  <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
                    <span
                      style={{
                        width: 10,
                        height: 10,
                        borderRadius: 999,
                        background: swatch.stroke,
                        flexShrink: 0,
                      }}
                    />
                    <span style={{ fontSize: 13, fontWeight: active ? 700 : 500 }}>
                      {node.title_i18n.ar}
                    </span>
                  </div>
                  <div style={{ fontSize: 11, color: s.textMuted, display: 'flex', justifyContent: 'space-between' }}>
                    <span>
                      {node.node_type === 'shared_stem_hub'
                        ? 'محور لفظي مشترك (PD-14)'
                        : node.node_type === 'theme'
                        ? 'المحور الرئيسي'
                        : 'مقطع موضوعي'}
                    </span>
                    {range && (
                      <bdi dir="ltr">
                        {toArabicIndicDigits(range.start_verse)}–{toArabicIndicDigits(range.end_verse)}
                      </bdi>
                    )}
                  </div>
                </button>
              );
            })}
          </div>
        </aside>

        {/* Center Pane: Interactive Precomputed ELK Canvas + Mobile Simulator */}
        <main
          style={{
            padding: 24,
            overflow: 'auto',
            display: 'flex',
            flexDirection: 'column',
            alignItems: 'center',
            gap: 16,
          }}
        >
          <div style={{ fontSize: 12, color: s.textSecondary, display: 'flex', gap: 16, alignItems: 'center' }}>
            <span>محاكي العرض ({breakpoint}) • تخطيط محسب مسبقًا بـ ELK</span>
            <span
              style={{
                padding: '3px 10px',
                borderRadius: 999,
                background: s.bgElevated,
                border: `1px solid ${s.borderSubtle}`,
              }}
            >
              {editionId === WARSH_ID
                ? '⚠ صوت ورش قيد التدقيق السمعي — لا استبدال تلقائي'
                : '🔊 صوت الحصري مطابق (الكوفي ٤٦)'}
            </span>
          </div>

          <div
            style={{
              width: frameWidth,
              maxWidth: '100%',
              background: s.bgSurface,
              border: `2px solid ${s.borderSubtle}`,
              borderRadius: breakpoint === 'tablet_desktop' ? 18 : 28,
              padding: 16,
              boxShadow: themeMode === 'light' ? '0 10px 30px rgba(26,36,33,0.06)' : '0 10px 30px rgba(0,0,0,0.45)',
            }}
          >
            <div style={{ textAlign: 'center', marginBottom: 14 }}>
              <div style={{ fontSize: 19, fontWeight: 700, color: s.brandPrimary }}>{doc.surah_name_ar}</div>
              <div style={{ fontSize: 12, color: s.textMuted }}>
                {editionId === HAFS_ID ? 'حفص عن عاصم • الكوفي' : 'ورش عن نافع • المدني الأخير'} —{' '}
                <bdi>{toArabicIndicDigits(editionBinding?.expected_verse_count ?? 0)}</bdi> آية
              </div>
            </div>

            <div style={{ overflowX: 'auto', paddingBottom: 8 }}>
              <div
                style={{
                  position: 'relative',
                  width: layout.width,
                  height: Math.max(layout.height + 24, 520),
                  margin: '0 auto',
                  direction: 'ltr',
                }}
              >
                {/* Layer 1: SVG Semantic Edges Underneath */}
                <svg
                  width={layout.width}
                  height={layout.height + 24}
                  viewBox={`0 0 ${layout.width} ${layout.height + 24}`}
                  style={{ position: 'absolute', inset: 0, pointerEvents: 'none', overflow: 'visible' }}
                >
                  <defs>
                    <marker id="aa-arrow" markerWidth="8" markerHeight="8" refX="6" refY="4" orient="auto">
                      <path d="M0,0 L8,4 L0,8 Z" fill={s.textMuted} />
                    </marker>
                  </defs>
                  {layout.edges.map((pe) => {
                    const edgeMeta = doc.edges.find((e) => e.edge_id === pe.edge_id);
                    if (!edgeMeta || pe.points.length < 2) return null;
                    const relStyle = tokens.relationships[edgeMeta.relationship_type];
                    const color = themeMode === 'light' ? relStyle.lightColor : relStyle.darkColor;
                    const d = pe.points
                      .map((p, idx) => `${idx === 0 ? 'M' : 'L'} ${p.x} ${p.y}`)
                      .join(' ');
                    return (
                      <path
                        key={pe.edge_id}
                        d={d}
                        fill="none"
                        stroke={color}
                        strokeWidth={relStyle.strokeWidth}
                        strokeDasharray={relStyle.dashArray}
                        markerEnd="url(#aa-arrow)"
                      />
                    );
                  })}
                </svg>

                {/* Layer 2: HTML RTL Node Cards (Crisp Arabic Shaping & Wrapping!) */}
                {layout.nodes.map((pn) => {
                  const node = nodeById.get(pn.node_id);
                  if (!node) return null;
                  const swatch = tokens.thematic[node.color_token];
                  const active = node.node_id === selectedNode.node_id;
                  const range = node.edition_ranges[editionId];
                  return (
                    <button
                      key={pn.node_id}
                      type="button"
                      onClick={() => setSelectedNodeId(node.node_id)}
                      style={{
                        position: 'absolute',
                        left: pn.x,
                        top: pn.y,
                        width: pn.width,
                        minHeight: pn.height,
                        direction: 'rtl',
                        textAlign: 'right',
                        background: swatch.fill,
                        border: `${active ? 2.5 : 1.5}px solid ${swatch.stroke}`,
                        borderRightWidth: 5,
                        borderRadius: 14,
                        padding: '10px 14px',
                        display: 'flex',
                        flexDirection: 'column',
                        justifyContent: 'center',
                        gap: 4,
                        boxShadow: active
                          ? `0 0 0 3px ${swatch.stroke}28`
                          : themeMode === 'light'
                          ? '0 2px 6px rgba(26,36,33,0.05)'
                          : 'none',
                        zIndex: active ? 3 : 2,
                      }}
                    >
                      <span style={{ fontSize: 13, fontWeight: 700, color: swatch.text, lineHeight: 1.4 }}>
                        {node.title_i18n.ar}
                      </span>
                      {range && (
                        <span style={{ fontSize: 11, color: s.textSecondary }}>
                          الآيات{' '}
                          <bdi dir="ltr">
                            {toArabicIndicDigits(range.start_verse)}–{toArabicIndicDigits(range.end_verse)}
                          </bdi>
                        </span>
                      )}
                    </button>
                  );
                })}

                {/* Layer 3: Semantic Edge Label Pills (Always Above Lines & Never Clipped!) */}
                {layout.edges.map((pe) => {
                  const edgeMeta = doc.edges.find((e) => e.edge_id === pe.edge_id);
                  if (!edgeMeta || pe.points.length < 2) return null;
                  const relStyle = tokens.relationships[edgeMeta.relationship_type];
                  const color = themeMode === 'light' ? relStyle.lightColor : relStyle.darkColor;
                  const p0 = pe.points[0]!;
                  const pLast = pe.points[pe.points.length - 1]!;
                  const midX = (p0.x + pLast.x) / 2;
                  const midY = (p0.y + pLast.y) / 2;
                  return (
                    <div
                      key={`lbl-${pe.edge_id}`}
                      style={{
                        position: 'absolute',
                        left: midX,
                        top: midY,
                        transform: 'translate(-50%, -50%)',
                        direction: 'rtl',
                        background: s.bgSurface,
                        border: `1px solid ${color}`,
                        color: s.textPrimary,
                        borderRadius: 999,
                        padding: '2px 9px',
                        fontSize: 10,
                        fontWeight: 600,
                        whiteSpace: 'nowrap',
                        zIndex: 4,
                        pointerEvents: 'none',
                        boxShadow: '0 1px 4px rgba(0,0,0,0.08)',
                      }}
                    >
                      {edgeMeta.label_i18n.ar}
                    </div>
                  );
                })}
              </div>
            </div>
          </div>
        </main>

        {/* Left/End Pane: Inspector, 14 Validators & Governance Gate */}
        <aside
          style={{
            background: s.bgSurface,
            borderInlineStart: `1px solid ${s.borderSubtle}`,
            padding: 16,
            overflowY: 'auto',
            display: 'flex',
            flexDirection: 'column',
            gap: 14,
          }}
        >
          <div style={{ display: 'flex', gap: 6, background: s.bgElevated, padding: 4, borderRadius: 12 }}>
            {(
              [
                ['inspector', 'المفتش'],
                ['validators', 'المدققات ١٤'],
                ['gates', 'بوابات النشر'],
              ] as const
            ).map(([id, label]) => (
              <button
                key={id}
                onClick={() => setActiveTab(id)}
                style={{
                  flex: 1,
                  padding: '7px 8px',
                  borderRadius: 9,
                  border: 'none',
                  fontSize: 12,
                  fontWeight: activeTab === id ? 700 : 500,
                  background: activeTab === id ? s.bgSurface : 'transparent',
                  color: activeTab === id ? s.brandPrimary : s.textSecondary,
                }}
              >
                {label}
              </button>
            ))}
          </div>

          {activeTab === 'inspector' && (
            <div style={{ display: 'flex', flexDirection: 'column', gap: 12, fontSize: 13 }}>
              <div style={cardStyle(s)}>
                <div style={{ fontSize: 11, color: s.textMuted, marginBottom: 4 }}>النص القرآني الموثق</div>
                <div style={{ fontWeight: 600, color: s.brandPrimary }}>🔒 للقراءة فقط — غير قابل للتعديل</div>
                <div style={{ fontSize: 11, color: s.textMuted, marginTop: 4 }}>
                  Hash: <code>{editionBinding?.sha256_surah_hash.slice(0, 18)}…</code>
                </div>
              </div>

              <div style={cardStyle(s)}>
                <div style={{ fontSize: 11, color: s.textMuted }}>العقدة المحددة</div>
                <div style={{ fontWeight: 700, fontSize: 15, marginTop: 4 }}>{selectedNode.title_i18n.ar}</div>
                {selectedNode.hint_i18n?.ar && (
                  <div style={{ color: s.textSecondary, marginTop: 6, lineHeight: 1.6 }}>
                    {selectedNode.hint_i18n.ar}
                  </div>
                )}
                <div style={{ marginTop: 10, display: 'flex', flexWrap: 'wrap', gap: 6 }}>
                  <span style={badgeStyle(s)}>حفص: {selectedNode.edition_ranges[HAFS_ID] ? `${selectedNode.edition_ranges[HAFS_ID].start_verse}–${selectedNode.edition_ranges[HAFS_ID].end_verse}` : '—'}</span>
                  <span style={badgeStyle(s)}>ورش: {selectedNode.edition_ranges[WARSH_ID] ? `${selectedNode.edition_ranges[WARSH_ID].start_verse}–${selectedNode.edition_ranges[WARSH_ID].end_verse}` : '—'}</span>
                </div>
              </div>

              <div style={cardStyle(s)}>
                <div style={{ fontSize: 11, color: s.textMuted, marginBottom: 6 }}>المصادر التفسيرية</div>
                {selectedNode.source_citations.length === 0 ? (
                  <div style={{ color: s.textMuted, fontSize: 12 }}>لا يوجد استشهاد مباشر على هذا العنصر.</div>
                ) : (
                  selectedNode.source_citations.map((c, idx) => (
                    <div key={idx} style={{ fontSize: 12, padding: '4px 0', borderBottom: idx < selectedNode.source_citations.length - 1 ? `1px solid ${s.borderSubtle}` : 'none' }}>
                      <strong>{c.source_id}</strong> • {c.reference_locator} ({c.citation_kind})
                    </div>
                  ))
                )}
              </div>

              <div style={cardStyle(s)}>
                <div style={{ fontSize: 11, color: s.textMuted, marginBottom: 6 }}>الروابط الدلالية ({connectedEdges.length})</div>
                {connectedEdges.map((e) => (
                  <div key={e.edge_id} style={{ fontSize: 12, marginBottom: 6 }}>
                    <strong>{t('ar', `rel.${e.relationship_type}`)}</strong>: {e.label_i18n.ar}
                  </div>
                ))}
              </div>
            </div>
          )}

          {activeTab === 'validators' && (
            <div style={{ display: 'flex', flexDirection: 'column', gap: 6 }}>
              {(report?.checks ?? []).map((chk) => (
                <div key={chk.code} style={{ ...cardStyle(s), padding: '8px 10px', display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                  <div>
                    <div style={{ fontSize: 12, fontWeight: 700 }}>{chk.code} — {chk.name}</div>
                    {chk.details.length > 0 && (
                      <div style={{ fontSize: 11, color: tokens.thematic.theme_terracotta.text }}>{chk.details[0]}</div>
                    )}
                  </div>
                  <span style={{ fontSize: 13, fontWeight: 700, color: chk.passed ? tokens.thematic.theme_emerald_earth.stroke : tokens.thematic.theme_terracotta.stroke }}>
                    {chk.passed ? '✓' : '✗'}
                  </span>
                </div>
              ))}
            </div>
          )}

          {activeTab === 'gates' && (
            <div style={{ display: 'flex', flexDirection: 'column', gap: 10, fontSize: 12 }}>
              <div style={cardStyle(s)}>
                <div style={{ fontWeight: 700, marginBottom: 4 }}>بوابة البيتا (المؤسس)</div>
                <div style={{ color: s.textSecondary }}>
                  الحالة: <strong>مفعّلة للبيتا المغلقة</strong> مع وسم واضح: «نسخة تجريبية موثقة المصادر».
                </div>
              </div>
              <div style={cardStyle(s)}>
                <div style={{ fontWeight: 700, marginBottom: 4 }}>بوابة النشر العام (مراجعة علمية متخصصة)</div>
                <div style={{ color: s.textSecondary, marginBottom: 8 }}>
                  تفرض قاعدة البيانات قفلًا يمنع الانتقال إلى <code>published</code> دون توقيع مراجع علمي مؤهل.
                </div>
                <button
                  disabled
                  style={{
                    width: '100%',
                    padding: '9px 12px',
                    borderRadius: 10,
                    border: `1px solid ${s.borderSubtle}`,
                    background: s.bgElevated,
                    color: s.textMuted,
                    fontWeight: 600,
                    cursor: 'not-allowed',
                  }}
                >
                  🔒 النشر العام مقفل لحين الاعتماد العلمي
                </button>
              </div>
            </div>
          )}
        </aside>
      </div>
    </div>
  );
}

function pillStyle(s: ReturnType<typeof getThemeTokens>['surfaces']) {
  return {
    padding: '6px 12px',
    borderRadius: 10,
    border: `1px solid ${s.borderSubtle}`,
    background: s.bgElevated,
    color: s.textPrimary,
    fontSize: 12,
    fontWeight: 500 as const,
  };
}

function cardStyle(s: ReturnType<typeof getThemeTokens>['surfaces']) {
  return {
    background: s.bgElevated,
    border: `1px solid ${s.borderSubtle}`,
    borderRadius: 12,
    padding: 12,
  };
}

function badgeStyle(s: ReturnType<typeof getThemeTokens>['surfaces']) {
  return {
    padding: '3px 8px',
    borderRadius: 999,
    fontSize: 11,
    background: s.bgSurface,
    border: `1px solid ${s.borderSubtle}`,
    color: s.textSecondary,
  };
}
