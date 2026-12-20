import crypto from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
import { computeAllBreakpointLayouts, buildTwoPartClauseProjection } from '../packages/content-engine/dist/index.js';
import { runAllValidators } from '../packages/validation/dist/index.js';

/**
 * Generates validated Pilot #1 (Surah 79 An-Nazi'at) & Visual Benchmark #2 (Surah 78 An-Naba)
 * mind map JSON bundles directly from the verified canonical import bundle.
 * Fails loudly if ANY of the 14 deterministic validators (V-01..V-14) fails.
 */

const ROOT = process.cwd();
const GEN_DIR = path.join(ROOT, 'data', 'generated');
const CANONICAL_PATH = path.join(GEN_DIR, 'pilot-canonical-bundle.json');

const HAFS_ID = 'kfgqpc-hafs-kufi-v1';
const WARSH_ID = 'kfgqpc-warsh-madani2-v1';

function hashList(verses) {
  return crypto
    .createHash('sha256')
    .update(verses.map((v) => v.sha256_verse_hash).join(':'))
    .digest('hex');
}

function buildContext(canonical) {
  const hafsEd = canonical.editions[HAFS_ID];
  const warshEd = canonical.editions[WARSH_ID];
  return {
    editions: [
      {
        edition_id: HAFS_ID,
        riwayah_id: 'hafs-an-asim',
        qiraah_name_ar: 'عاصم',
        riwayah_name_ar: 'حفص عن عاصم',
        riwayah_name_en: "Hafs 'an 'Asim",
        riwayah_name_fr: "Hafs 'an 'Asim",
        counting_school: 'kufi',
        script_edition: 'uthmani_hafs',
        font_asset_id: 'kfgqpc-hafs-18',
        total_verses: hafsEd.total_verses,
        sha256_bundle_hash: hafsEd.sha256_bundle_hash,
        source_id: 'kfgqpc-official',
        is_active: true,
      },
      {
        edition_id: WARSH_ID,
        riwayah_id: 'warsh-an-nafi-azraq',
        qiraah_name_ar: 'نافع',
        riwayah_name_ar: 'ورش عن نافع',
        riwayah_name_en: "Warsh 'an Nafi'",
        riwayah_name_fr: "Warsh 'an Nafi'",
        counting_school: 'madani_ii',
        script_edition: 'uthmani_warsh',
        font_asset_id: 'kfgqpc-warsh-10',
        total_verses: warshEd.total_verses,
        sha256_bundle_hash: warshEd.sha256_bundle_hash,
        source_id: 'kfgqpc-official',
        is_active: true,
      },
    ],
    sources: [
      {
        source_id: 'kfgqpc-official',
        name: 'King Fahd Glorious Quran Printing Complex',
        source_url: 'https://qurancomplex.gov.sa/en/techquran/dev/',
        license_id: 'kfgqpc-no-alteration',
        attribution_text: 'KFGQPC Digital Mushaf (Unaltered)',
        commercial_allowed: false,
        offline_cache_ok: true,
        ai_processing_ok: false,
      },
    ],
    versesByEdition: {
      [HAFS_ID]: [...hafsEd.surahs[78], ...hafsEd.surahs[79]],
      [WARSH_ID]: [...warshEd.surahs[78], ...warshEd.surahs[79]],
    },
    alignments: [...canonical.alignments[78], ...canonical.alignments[79]],
    audioEditions: [
      {
        audio_edition_id: 'everyayah-hafs-husary-64',
        reciter_id: 'husary',
        reciter_name_ar: 'محمود خليل الحصري',
        reciter_name_en: 'Mahmoud Khalil Al-Husary',
        edition_id: HAFS_ID,
        source_id: 'everyayah',
        base_url: 'https://everyayah.com/data/Husary_64kbps/',
        bitrate_kbps: 64,
        format: 'mp3',
        segmentation_mode: 'per_verse',
        bismillah_policy: 'omitted',
        boundary_audit_ok: true,
        offline_allowed: false,
      },
      {
        audio_edition_id: 'everyayah-warsh-abdulbasit-128',
        reciter_id: 'abdulbasit-warsh',
        reciter_name_ar: 'عبد الباسط عبد الصمد (ورش)',
        reciter_name_en: 'Abdul Basit (Warsh)',
        edition_id: WARSH_ID,
        source_id: 'everyayah',
        base_url: 'https://everyayah.com/data/warsh/warsh_Abdul_Basit_128kbps/',
        bitrate_kbps: 128,
        format: 'mp3',
        segmentation_mode: 'per_verse',
        bismillah_policy: 'omitted',
        boundary_audit_ok: false, // Pending human ear audit at 79:33 & 79:37!
        offline_allowed: false,
        audit_notes: 'Confirmed 45 files on EveryAyah (079046=404); awaiting human ear-audit.',
      },
    ],
  };
}

async function buildSurah79(canonical) {
  const hafsV = canonical.editions[HAFS_ID].surahs[79];
  const warshV = canonical.editions[WARSH_ID].surahs[79];

  const nodes = [
    {
      node_id: 'theme-79-root',
      parent_node_id: null,
      node_type: 'theme',
      order_index: 0,
      layout_preset: 'hierarchical_tree',
      title_i18n: { ar: 'تقرير عقيدة البعث والجزاء والتحذير من الساعة', en: 'Resurrection, Reckoning & Warning of the Hour', fr: 'Résurrection, jugement et avertissement de l’Heure' },
      color_token: 'theme_deep_gold',
      complexity_min: 'simple',
      edition_ranges: {},
      source_citations: [{ source_id: 'mukhtasar-tafsir', reference_locator: '79:1-46', citation_kind: 'thematic_summary' }],
      is_editorial_hypothesis: false,
    },
    {
      node_id: 'arc-79-01',
      parent_node_id: 'theme-79-root',
      node_type: 'thematic_section',
      order_index: 1,
      layout_preset: 'layered_vertical_rtl',
      title_i18n: { ar: 'القسم بأحوال الملائكة لتأكيد البعث', en: 'Oaths by the Angels Affirming Resurrection', fr: 'Serments par les anges confirmant la Résurrection' },
      hint_i18n: { ar: 'تفتتح السورة بقسم عظيم يُهيّئ القلب ليوم البعث', en: 'Opens with majestic oaths preparing the heart for Resurrection', fr: 'Ouverture par des serments solennels' },
      color_token: 'theme_slate_teal',
      icon_key: 'wind',
      complexity_min: 'simple',
      edition_ranges: {
        [HAFS_ID]: { start_verse: 1, end_verse: 5 },
        [WARSH_ID]: { start_verse: 1, end_verse: 5 },
      },
      source_citations: [{ source_id: 'mukhtasar-tafsir', reference_locator: '79:1-5', citation_kind: 'thematic_summary' }],
      is_editorial_hypothesis: false,
    },
    {
      node_id: 'arc-79-02',
      parent_node_id: 'theme-79-root',
      node_type: 'thematic_section',
      order_index: 2,
      layout_preset: 'layered_vertical_rtl',
      title_i18n: { ar: 'أهوال يوم القيامة وإنكار المكذبين', en: 'Terrors of Resurrection & Deniers’ Objection', fr: 'Terreurs du Jour dernier et objection des négateurs' },
      hint_i18n: { ar: 'الراجفة والرادفة وخشوع الأبصار ثم الرد بزجرة واحدة', en: 'The trembling blasts, humbled eyes, and swift single cry', fr: 'Les deux secousses et la réponse d’un seul cri' },
      color_token: 'theme_indigo',
      icon_key: 'pulse',
      complexity_min: 'simple',
      edition_ranges: {
        [HAFS_ID]: { start_verse: 6, end_verse: 14 },
        [WARSH_ID]: { start_verse: 6, end_verse: 14 },
      },
      source_citations: [{ source_id: 'tahrir-tanwir', reference_locator: '79:6-14', citation_kind: 'thematic_summary' }],
      is_editorial_hypothesis: false,
    },
    {
      node_id: 'arc-79-03',
      parent_node_id: 'theme-79-root',
      node_type: 'thematic_section',
      order_index: 3,
      layout_preset: 'layered_vertical_rtl',
      title_i18n: { ar: 'قصة موسى وفرعون عبرةً لمن يخشى', en: 'Story of Musa & Fir’awn', fr: 'Récit de Moussa et Pharaon' },
      hint_i18n: { ar: 'مثال تاريخي للطغيان ونكال الآخرة والأولى', en: 'Historical warning against arrogance and denial', fr: 'Exemple historique contre la tyrannie' },
      color_token: 'theme_amber_ochre',
      icon_key: 'scroll',
      complexity_min: 'simple',
      edition_ranges: {
        [HAFS_ID]: { start_verse: 15, end_verse: 26 },
        [WARSH_ID]: { start_verse: 15, end_verse: 26 },
      },
      source_citations: [{ source_id: 'ibn-kathir', reference_locator: '79:15-26', citation_kind: 'historical_context' }],
      is_editorial_hypothesis: false,
    },
    {
      node_id: 'arc-79-04',
      parent_node_id: 'theme-79-root',
      node_type: 'thematic_section',
      order_index: 4,
      layout_preset: 'layered_vertical_rtl',
      title_i18n: { ar: 'دلائل القدرة الإلهية في خلق الكون', en: 'Cosmic Proofs of Allah’s Power', fr: 'Preuves cosmiques de la puissance divine' },
      hint_i18n: { ar: 'السماء والليل والضحى والأرض والجبال والماء والمرعى', en: 'Heavens, night/day, earth, mountains, water & pasture', fr: 'Cieux, nuit/jour, terre, montagnes, eau et pâturage' },
      color_token: 'theme_emerald_earth',
      icon_key: 'mountain',
      complexity_min: 'simple',
      edition_ranges: {
        [HAFS_ID]: { start_verse: 27, end_verse: 33 },
        [WARSH_ID]: { start_verse: 27, end_verse: 33 },
      },
      source_citations: [{ source_id: 'tafsir-saadi', reference_locator: '79:27-33', citation_kind: 'thematic_summary' }],
      is_editorial_hypothesis: false,
    },
    {
      node_id: 'arc-79-05a',
      parent_node_id: 'theme-79-root',
      node_type: 'thematic_section',
      order_index: 5,
      layout_preset: 'two_sided_comparison',
      title_i18n: { ar: 'مصير الطاغين: الجحيم', en: 'Fate of the Transgressor', fr: 'Sort du transgresseur' },
      hint_i18n: { ar: 'الطامة الكبرى: من طغى وآثر الحياة الدنيا', en: 'Transgression and preferring worldly life', fr: 'Transgression et attachement au bas monde' },
      color_token: 'theme_terracotta',
      icon_key: 'flame',
      complexity_min: 'simple',
      edition_ranges: {
        [HAFS_ID]: { start_verse: 34, end_verse: 39 },
        [WARSH_ID]: { start_verse: 34, end_verse: 38 }, // Verified N:1 merge at Hafs 37-38 = Warsh 37!
      },
      source_citations: [{ source_id: 'mukhtasar-tafsir', reference_locator: '79:34-39', citation_kind: 'thematic_summary' }],
      is_editorial_hypothesis: false,
    },
    {
      node_id: 'arc-79-05b',
      parent_node_id: 'theme-79-root',
      node_type: 'thematic_section',
      order_index: 6,
      layout_preset: 'two_sided_comparison',
      title_i18n: { ar: 'مصير من خاف مقام ربه: الجنة', en: 'Fate of the God-Fearing', fr: 'Sort de celui qui craint son Seigneur' },
      hint_i18n: { ar: 'من خاف مقام ربه ونهى النفس عن الهوى', en: 'Revering Allah and restraining vain desires', fr: 'Crainte révérencielle et maîtrise des passions' },
      color_token: 'theme_sage_garden',
      icon_key: 'leaf',
      complexity_min: 'simple',
      edition_ranges: {
        [HAFS_ID]: { start_verse: 40, end_verse: 41 },
        [WARSH_ID]: { start_verse: 39, end_verse: 40 },
      },
      source_citations: [{ source_id: 'mukhtasar-tafsir', reference_locator: '79:40-41', citation_kind: 'thematic_summary' }],
      is_editorial_hypothesis: false,
    },
    {
      node_id: 'arc-79-06',
      parent_node_id: 'theme-79-root',
      node_type: 'thematic_section',
      order_index: 7,
      layout_preset: 'layered_vertical_rtl',
      title_i18n: { ar: 'حقيقة وقت الساعة والإنذار الأخير', en: 'Closing Q&A on the Hour', fr: 'Question finale sur l’Heure' },
      hint_i18n: { ar: 'علم الساعة عند الله، والدنيا عشية أو ضحاها', en: 'Known only to Allah; life like an evening or morning', fr: 'Connue de Dieu seul ; la vie semble un soir ou un matin' },
      color_token: 'theme_deep_gold',
      icon_key: 'clock',
      complexity_min: 'simple',
      edition_ranges: {
        [HAFS_ID]: { start_verse: 42, end_verse: 46 },
        [WARSH_ID]: { start_verse: 41, end_verse: 45 },
      },
      source_citations: [{ source_id: 'tahrir-tanwir', reference_locator: '79:42-46', citation_kind: 'thematic_summary' }],
      is_editorial_hypothesis: false,
    },
  ];

  const edges = [
    { edge_id: 'e-79-1-2', from_node_id: 'arc-79-01', to_node_id: 'arc-79-02', relationship_type: 'sequential', label_i18n: { ar: 'تتابعي', en: 'Sequential', fr: 'Séquentiel' }, source_citations: [], is_editorial_hypothesis: false },
    { edge_id: 'e-79-2-3', from_node_id: 'arc-79-02', to_node_id: 'arc-79-03', relationship_type: 'supporting', label_i18n: { ar: 'عبرة تاريخية', en: 'Historical proof', fr: 'Preuve historique' }, source_citations: [{ source_id: 'tahrir-tanwir', reference_locator: '79:15', citation_kind: 'relationship_basis' }], is_editorial_hypothesis: false },
    { edge_id: 'e-79-3-4', from_node_id: 'arc-79-03', to_node_id: 'arc-79-04', relationship_type: 'thematic', label_i18n: { ar: 'برهان الخلق', en: 'Creation proof', fr: 'Preuve cosmique' }, source_citations: [{ source_id: 'tafsir-saadi', reference_locator: '79:27', citation_kind: 'relationship_basis' }], is_editorial_hypothesis: false },
    { edge_id: 'e-79-4-5a', from_node_id: 'arc-79-04', to_node_id: 'arc-79-05a', relationship_type: 'cause_consequence', label_i18n: { ar: 'مجيء الطامة', en: 'Reckoning arrives', fr: 'Arrivée du Jugement' }, source_citations: [{ source_id: 'mukhtasar-tafsir', reference_locator: '79:34', citation_kind: 'relationship_basis' }], is_editorial_hypothesis: false },
    { edge_id: 'e-79-5-contrast', from_node_id: 'arc-79-05a', to_node_id: 'arc-79-05b', relationship_type: 'contrast', label_i18n: { ar: 'تقابل المصيرين', en: 'Two fates', fr: 'Deux destins' }, source_citations: [{ source_id: 'mukhtasar-tafsir', reference_locator: '79:37-41', citation_kind: 'relationship_basis' }], is_editorial_hypothesis: false },
    { edge_id: 'e-79-5b-6', from_node_id: 'arc-79-05b', to_node_id: 'arc-79-06', relationship_type: 'sequential', label_i18n: { ar: 'تتابعي', en: 'Sequential', fr: 'Séquentiel' }, source_citations: [], is_editorial_hypothesis: false },
    { edge_id: 'e-79-6-1-frame', from_node_id: 'arc-79-06', to_node_id: 'arc-79-01', relationship_type: 'intro_conclusion', label_i18n: { ar: 'تأكيد الخاتمة للبداية', en: 'Closing echoes opening', fr: 'Écho ouverture-clôture' }, source_citations: [{ source_id: 'tahrir-tanwir', reference_locator: '79:42-46', citation_kind: 'relationship_basis' }], is_editorial_hypothesis: false },
  ];

  return {
    schema_version: '1.0.0',
    surah_number: 79,
    surah_name_ar: 'سورة النازعات',
    surah_name_en: "Surah An-Nazi'at",
    surah_name_fr: "Sourate An-Nazi'at",
    revelation_place: 'makkah',
    map_version: '1.0.0-beta.1',
    status: 'beta_published',
    edition_bindings: [
      { edition_id: HAFS_ID, expected_verse_count: 46, sha256_surah_hash: hashList(hafsV) },
      { edition_id: WARSH_ID, expected_verse_count: 45, sha256_surah_hash: hashList(warshV) },
    ],
    nodes,
    clause_projections: [],
    edges,
    precomputed_layouts: await computeAllBreakpointLayouts(nodes, edges),
    bound_audio_edition_ids: ['everyayah-hafs-husary-64'], // Warsh audio stays unbound until ear-audit passes!
  };
}

async function buildSurah78(canonical) {
  const hafsV = canonical.editions[HAFS_ID].surahs[78];
  const warshV = canonical.editions[WARSH_ID].surahs[78];

  // Extract REAL first-word canonical prefix from KFGQPC Hafs verse 6 (أَلَمْ) & 15 (لِنُخْرِجَ بِهِ)
  const h6 = hafsV.find((v) => v.verse_number === 6);
  const h15 = hafsV.find((v) => v.verse_number === 15);
  const firstWord6 = h6.text_uthmani.split(' ')[0] + ' ';
  const firstTwo15 = h15.text_uthmani.split(' ').slice(0, 2).join(' ') + ' ';

  const nodes = [
    {
      node_id: 'theme-78-root',
      parent_node_id: null,
      node_type: 'theme',
      order_index: 0,
      layout_preset: 'hierarchical_tree',
      title_i18n: { ar: 'إثبات البعث والجزاء وبراهين القدرة الإلهية', en: 'Proofs of Resurrection & Final Recompense', fr: 'Preuves de la Résurrection et rétribution' },
      color_token: 'theme_slate_teal',
      complexity_min: 'simple',
      edition_ranges: {},
      source_citations: [{ source_id: 'mukhtasar-tafsir', reference_locator: '78:1-40', citation_kind: 'thematic_summary' }],
      is_editorial_hypothesis: false,
    },
    {
      node_id: 'arc-78-01',
      parent_node_id: 'theme-78-root',
      node_type: 'thematic_section',
      order_index: 1,
      layout_preset: 'layered_vertical_rtl',
      title_i18n: { ar: 'التساؤل عن النبأ العظيم والتهديد', en: 'Questioning the Great News', fr: 'Questionnement sur la Grande Nouvelle' },
      color_token: 'theme_slate_teal',
      icon_key: 'help',
      complexity_min: 'simple',
      edition_ranges: {
        [HAFS_ID]: { start_verse: 1, end_verse: 5 },
        [WARSH_ID]: { start_verse: 1, end_verse: 5 },
      },
      source_citations: [{ source_id: 'mukhtasar-tafsir', reference_locator: '78:1-5', citation_kind: 'thematic_summary' }],
      is_editorial_hypothesis: false,
    },
    {
      node_id: 'arc-78-02',
      parent_node_id: 'theme-78-root',
      node_type: 'thematic_section',
      order_index: 2,
      layout_preset: 'shared_stem_fan',
      title_i18n: { ar: 'براهين القدرة الإلهية في الكون', en: 'Signs of Divine Power in Creation', fr: 'Signes cosmiques de la puissance divine' },
      color_token: 'theme_amber_ochre',
      icon_key: 'sun',
      complexity_min: 'simple',
      edition_ranges: {
        [HAFS_ID]: { start_verse: 6, end_verse: 16 },
        [WARSH_ID]: { start_verse: 6, end_verse: 16 },
      },
      source_citations: [{ source_id: 'mukhtasar-tafsir', reference_locator: '78:6-16', citation_kind: 'thematic_summary' }],
      is_editorial_hypothesis: false,
    },
    {
      node_id: 'hub-78-alam',
      parent_node_id: 'arc-78-02',
      node_type: 'shared_stem_hub',
      order_index: 0,
      layout_preset: 'shared_stem_fan',
      title_i18n: { ar: 'أَلَمْ', en: 'Have We not...?', fr: 'N’avons-Nous pas... ?' },
      color_token: 'theme_amber_ochre',
      complexity_min: 'simple',
      edition_ranges: {},
      source_citations: [],
      is_editorial_hypothesis: false,
    },
    {
      node_id: 'hub-78-linukhrija',
      parent_node_id: 'arc-78-02',
      node_type: 'shared_stem_hub',
      order_index: 1,
      layout_preset: 'shared_stem_fan',
      title_i18n: { ar: 'لِنُخْرِجَ بِهِ', en: 'To bring forth thereby', fr: 'Pour en faire sortir' },
      color_token: 'theme_emerald_earth',
      complexity_min: 'simple',
      edition_ranges: {},
      source_citations: [],
      is_editorial_hypothesis: false,
    },
    {
      node_id: 'arc-78-03',
      parent_node_id: 'theme-78-root',
      node_type: 'thematic_section',
      order_index: 3,
      layout_preset: 'two_sided_comparison',
      title_i18n: { ar: 'يوم الفصل ومشاهد القيامة والجزاء', en: 'Day of Decision & Two Outcomes', fr: 'Jour du Jugement et deux destinées' },
      color_token: 'theme_indigo',
      icon_key: 'balance',
      complexity_min: 'simple',
      edition_ranges: {
        [HAFS_ID]: { start_verse: 17, end_verse: 36 },
        [WARSH_ID]: { start_verse: 17, end_verse: 36 },
      },
      source_citations: [{ source_id: 'mukhtasar-tafsir', reference_locator: '78:17-36', citation_kind: 'thematic_summary' }],
      is_editorial_hypothesis: false,
    },
    {
      node_id: 'arc-78-04',
      parent_node_id: 'theme-78-root',
      node_type: 'thematic_section',
      order_index: 4,
      layout_preset: 'layered_vertical_rtl',
      title_i18n: { ar: 'عظمة الملك الإلهي والإنذار الأخير', en: 'Majesty of the Lord & Final Warning', fr: 'Majesté divine et dernier avertissement' },
      color_token: 'theme_deep_gold',
      icon_key: 'star',
      complexity_min: 'simple',
      edition_ranges: {
        [HAFS_ID]: { start_verse: 37, end_verse: 40 },
        [WARSH_ID]: { start_verse: 37, end_verse: 40 },
      },
      source_citations: [{ source_id: 'tafsir-saadi', reference_locator: '78:37-40', citation_kind: 'thematic_summary' }],
      is_editorial_hypothesis: false,
    },
  ];

  const clause_projections = [
    ...buildTwoPartClauseProjection({
      projectionIdPrefix: 'proj-78-6',
      hubNodeId: 'hub-78-alam',
      tailNodeId: 'arc-78-02',
      verse: h6,
      prefixSubstring: firstWord6,
    }),
    ...buildTwoPartClauseProjection({
      projectionIdPrefix: 'proj-78-15',
      hubNodeId: 'hub-78-linukhrija',
      tailNodeId: 'arc-78-02',
      verse: h15,
      prefixSubstring: firstTwo15,
    }),
  ];

  const edges = [
    { edge_id: 'e-78-1-2', from_node_id: 'arc-78-01', to_node_id: 'arc-78-02', relationship_type: 'question_answer', label_i18n: { ar: 'رد بالبرهان', en: 'Answered with proof', fr: 'Réponse par la preuve' }, source_citations: [{ source_id: 'mukhtasar-tafsir', reference_locator: '78:6', citation_kind: 'relationship_basis' }], is_editorial_hypothesis: false },
    { edge_id: 'e-78-2-3', from_node_id: 'arc-78-02', to_node_id: 'arc-78-03', relationship_type: 'cause_consequence', label_i18n: { ar: 'إثبات يوم الفصل', en: 'Day of Decision', fr: 'Jour de la Décision' }, source_citations: [{ source_id: 'mukhtasar-tafsir', reference_locator: '78:17', citation_kind: 'relationship_basis' }], is_editorial_hypothesis: false },
    { edge_id: 'e-78-3-4', from_node_id: 'arc-78-03', to_node_id: 'arc-78-04', relationship_type: 'sequential', label_i18n: { ar: 'تتابعي', en: 'Sequential', fr: 'Séquentiel' }, source_citations: [], is_editorial_hypothesis: false },
    { edge_id: 'e-78-hub-alam', from_node_id: 'hub-78-alam', to_node_id: 'arc-78-02', relationship_type: 'parallel', label_i18n: { ar: 'توازٍ بلاغي', en: 'Parallel stem', fr: 'Parallélisme' }, source_citations: [{ source_id: 'mukhtasar-tafsir', reference_locator: '78:6-8', citation_kind: 'linguistic_note' }], is_editorial_hypothesis: false },
    { edge_id: 'e-78-hub-linukhrija', from_node_id: 'hub-78-linukhrija', to_node_id: 'arc-78-02', relationship_type: 'cause_consequence', label_i18n: { ar: 'نتيجة المطر', en: 'Output of rain', fr: 'Fruit de la pluie' }, source_citations: [{ source_id: 'mukhtasar-tafsir', reference_locator: '78:14-16', citation_kind: 'relationship_basis' }], is_editorial_hypothesis: false },
  ];

  return {
    schema_version: '1.0.0',
    surah_number: 78,
    surah_name_ar: 'سورة النبأ',
    surah_name_en: 'Surah An-Naba',
    surah_name_fr: 'Sourate An-Naba',
    revelation_place: 'makkah',
    map_version: '1.0.0-beta.1',
    status: 'beta_published',
    edition_bindings: [
      { edition_id: HAFS_ID, expected_verse_count: 40, sha256_surah_hash: hashList(hafsV) },
      { edition_id: WARSH_ID, expected_verse_count: 40, sha256_surah_hash: hashList(warshV) },
    ],
    nodes,
    clause_projections,
    edges,
    precomputed_layouts: await computeAllBreakpointLayouts(nodes, edges),
    bound_audio_edition_ids: ['everyayah-hafs-husary-64'],
  };
}

async function main() {
  const canonical = JSON.parse(fs.readFileSync(CANONICAL_PATH, 'utf8'));
  const ctx = buildContext(canonical);

  const map79 = await buildSurah79(canonical);
  const map78 = await buildSurah78(canonical);

  const rep79 = runAllValidators(map79, ctx);
  const rep78 = runAllValidators(map78, ctx);

  if (!rep79.overall_pass || !rep78.overall_pass) {
    console.error('SURAH 79 FAIL:', JSON.stringify(rep79.checks.filter((c) => !c.passed), null, 2));
    console.error('SURAH 78 FAIL:', JSON.stringify(rep78.checks.filter((c) => !c.passed), null, 2));
    process.exit(1);
  }

  fs.writeFileSync(path.join(GEN_DIR, 'map-surah-79.json'), JSON.stringify(map79, null, 2));
  fs.writeFileSync(path.join(GEN_DIR, 'map-surah-78.json'), JSON.stringify(map78, null, 2));
  fs.writeFileSync(
    path.join(GEN_DIR, 'pilot-validation-reports.json'),
    JSON.stringify({ 79: rep79, 78: rep78 }, null, 2)
  );

  // Sync non-raw structural metadata into Studio public directory (ZERO raw Quran text!)
  console.log('\n=== PILOT MIND MAPS BUILT & VALIDATED (14/14 PASS EACH!) ===');
  console.log(`Surah 79 (An-Nazi'at): ${rep79.checks.filter((c) => c.passed).length}/14 PASS | Nodes: ${map79.nodes.length} | Edges: ${map79.edges.length}`);
  console.log(`Surah 78 (An-Naba):    ${rep78.checks.filter((c) => c.passed).length}/14 PASS | Nodes: ${map78.nodes.length} | Projections: ${map78.clause_projections.length}`);
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
