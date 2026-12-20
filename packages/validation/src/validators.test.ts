import assert from 'node:assert/strict';
import crypto from 'node:crypto';
import test from 'node:test';
import type { MindMapDocument } from '@ayahatlas/shared-types';
import { assertSourceAllowedForAi, runAllValidators, type ValidationContext } from './index.js';

const h = (t: string) => crypto.createHash('sha256').update(Buffer.from(t, 'utf8')).digest('hex');

function makeFixture(): { doc: MindMapDocument; ctx: ValidationContext } {
  const v1 = 'أَلَمْ نَجْعَلِ الْأَرْضَ مِهَادًا';
  const v2 = 'وَالْجِبَالَ أَوْتَادًا';
  const v3 = 'وَخَلَقْنَاكُمْ أَزْوَاجًا';
  const ctx: ValidationContext = {
    editions: [
      {
        edition_id: 'ed-hafs',
        riwayah_id: 'hafs',
        qiraah_name_ar: 'عاصم',
        riwayah_name_ar: 'حفص',
        riwayah_name_en: 'Hafs',
        riwayah_name_fr: 'Hafs',
        counting_school: 'kufi',
        script_edition: 'uthmani_hafs',
        font_asset_id: 'kfgqpc-hafs-18',
        total_verses: 6236,
        sha256_bundle_hash: h('bundle'),
        source_id: 'kfgqpc',
        is_active: true,
      },
    ],
    sources: [
      {
        source_id: 'qf-api',
        name: 'Quran Foundation API',
        source_url: 'https://api-docs.quran.foundation',
        license_id: 'qf-tos',
        attribution_text: 'QF',
        commercial_allowed: false,
        offline_cache_ok: true,
        ai_processing_ok: false,
      },
    ],
    versesByEdition: {
      'ed-hafs': [
        { verse_uid: 'u1', edition_id: 'ed-hafs', surah_number: 78, verse_number: 1, text_uthmani: v1, search_normalized: 'الم نجعل الارض مهادا', juz_number: 30, mushaf_page: 582, sha256_verse_hash: h(v1) },
        { verse_uid: 'u2', edition_id: 'ed-hafs', surah_number: 78, verse_number: 2, text_uthmani: v2, search_normalized: 'والجبال اوتادا', juz_number: 30, mushaf_page: 582, sha256_verse_hash: h(v2) },
        { verse_uid: 'u3', edition_id: 'ed-hafs', surah_number: 78, verse_number: 3, text_uthmani: v3, search_normalized: 'وخلقناكم ازواجا', juz_number: 30, mushaf_page: 582, sha256_verse_hash: h(v3) },
      ],
    },
    alignments: [],
    audioEditions: [
      {
        audio_edition_id: 'audio-bad',
        reciter_id: 'yassin',
        reciter_name_ar: 'ياسين',
        reciter_name_en: 'Yassin',
        edition_id: 'ed-hafs',
        source_id: 'everyayah',
        base_url: 'https://example.com',
        bitrate_kbps: 64,
        format: 'mp3',
        segmentation_mode: 'per_verse',
        bismillah_policy: 'omitted',
        boundary_audit_ok: false,
        offline_allowed: false,
      },
    ],
  };

  const prefixLen = Array.from('أَلَمْ ').length;
  const fullLen = Array.from(v1).length;
  const doc: MindMapDocument = {
    schema_version: '1.0.0',
    surah_number: 78,
    surah_name_ar: 'النبأ',
    surah_name_en: 'An-Naba',
    surah_name_fr: 'An-Naba',
    revelation_place: 'makkah',
    map_version: '1.0.0-test',
    status: 'draft',
    edition_bindings: [{ edition_id: 'ed-hafs', expected_verse_count: 3, sha256_surah_hash: h('s') }],
    nodes: [
      {
        node_id: 't1',
        parent_node_id: null,
        node_type: 'theme',
        order_index: 0,
        layout_preset: 'layered_vertical_rtl',
        title_i18n: { ar: 'دلائل القدرة' },
        color_token: 'theme_amber_ochre',
        complexity_min: 'simple',
        edition_ranges: {},
        source_citations: [{ source_id: 'mukhtasar', reference_locator: '78:6-8', citation_kind: 'thematic_summary' }],
        is_editorial_hypothesis: false,
      },
      {
        node_id: 's1',
        parent_node_id: 't1',
        node_type: 'thematic_section',
        order_index: 1,
        layout_preset: 'shared_stem_fan',
        title_i18n: { ar: 'الأرض والجبال' },
        color_token: 'theme_amber_ochre',
        complexity_min: 'simple',
        edition_ranges: { 'ed-hafs': { start_verse: 1, end_verse: 3 } },
        source_citations: [{ source_id: 'mukhtasar', reference_locator: '78:6-8', citation_kind: 'thematic_summary' }],
        is_editorial_hypothesis: false,
      },
      {
        node_id: 'hub1',
        parent_node_id: 's1',
        node_type: 'shared_stem_hub',
        order_index: 0,
        layout_preset: 'shared_stem_fan',
        title_i18n: { ar: 'ألم' },
        color_token: 'theme_amber_ochre',
        complexity_min: 'simple',
        edition_ranges: {},
        source_citations: [],
        is_editorial_hypothesis: false,
      },
    ],
    clause_projections: [
      {
        projection_id: 'p1',
        node_id: 'hub1',
        canonical_verse_uid: 'u1',
        edition_id: 'ed-hafs',
        surah_number: 78,
        verse_number: 1,
        start_codepoint: 0,
        end_codepoint: prefixLen,
        display_role: 'stem_hub',
        order_in_verse: 0,
      },
      {
        projection_id: 'p2',
        node_id: 's1',
        canonical_verse_uid: 'u1',
        edition_id: 'ed-hafs',
        surah_number: 78,
        verse_number: 1,
        start_codepoint: prefixLen,
        end_codepoint: fullLen,
        display_role: 'branch_tail',
        order_in_verse: 1,
      },
    ],
    edges: [
      {
        edge_id: 'e1',
        from_node_id: 'hub1',
        to_node_id: 's1',
        relationship_type: 'parallel',
        label_i18n: { ar: 'توازٍ' },
        source_citations: [{ source_id: 'mukhtasar', reference_locator: '78:6-8', citation_kind: 'linguistic_note' }],
        is_editorial_hypothesis: false,
      },
    ],
    precomputed_layouts: {
      compact_phone: { width: 0, height: 0, nodes: [], edges: [] },
      large_phone: { width: 0, height: 0, nodes: [], edges: [] },
      tablet_desktop: { width: 0, height: 0, nodes: [], edges: [] },
    },
  };
  return { doc, ctx };
}

test('runAllValidators passes valid fixture including PD-14 clause reassembly', () => {
  const { doc, ctx } = makeFixture();
  const report = runAllValidators(doc, ctx);
  assert.equal(report.overall_pass, true, JSON.stringify(report.checks.filter((c) => !c.passed)));
});

test('V-07 rejects corrupted clause projection slicing', () => {
  const { doc, ctx } = makeFixture();
  doc.clause_projections[0]!.end_codepoint = 3; // drops harakat/letters!
  const report = runAllValidators(doc, ctx);
  const v07 = report.checks.find((c) => c.code === 'V-07');
  assert.equal(v07?.passed, false);
});

test('V-13 blocks unaudited audio edition binding', () => {
  const { doc, ctx } = makeFixture();
  doc.bound_audio_edition_ids = ['audio-bad'];
  const report = runAllValidators(doc, ctx);
  const v13 = report.checks.find((c) => c.code === 'V-13');
  assert.equal(v13?.passed, false);
});

test('assertSourceAllowedForAi blocks Quran Foundation API source', () => {
  const { ctx } = makeFixture();
  assert.throws(() => assertSourceAllowedForAi(ctx.sources[0]!), /AI_POLICY_BLOCK/);
});
