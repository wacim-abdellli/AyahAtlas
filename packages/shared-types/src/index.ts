export type Locale = 'ar' | 'en' | 'fr';

export type ComplexityLevel = 'simple' | 'standard' | 'advanced';

export type CountingSchool =
  | 'kufi'
  | 'madani_i'
  | 'madani_ii'
  | 'makki'
  | 'basri'
  | 'shami';

export type ReviewStatus =
  | 'draft'
  | 'ai_analysis_pending'
  | 'ai_review_failed'
  | 'awaiting_owner_review'
  | 'beta_published'
  | 'awaiting_qualified_review'
  | 'approved'
  | 'published'
  | 'archived'
  | 'superseded';

export type NodeType =
  | 'theme'
  | 'thematic_section'
  | 'subsection'
  | 'verse_ref'
  | 'shared_stem_hub';

export type LayoutPreset =
  | 'layered_vertical_rtl'
  | 'horizontal_sequence_rtl'
  | 'two_sided_comparison'
  | 'hierarchical_tree'
  | 'radial_hub'
  | 'nested_thematic_groups'
  | 'shared_stem_fan';

export type SemanticRelationshipType =
  | 'sequential'
  | 'thematic'
  | 'parallel'
  | 'contrast'
  | 'cause_consequence'
  | 'chronological'
  | 'question_answer'
  | 'intro_conclusion'
  | 'supporting';

export type ThematicColorToken =
  | 'theme_slate_teal'
  | 'theme_indigo'
  | 'theme_amber_ochre'
  | 'theme_emerald_earth'
  | 'theme_sage_garden'
  | 'theme_terracotta'
  | 'theme_deep_gold';

export type MasteryStatus =
  | 'not_started'
  | 'currently_learning'
  | 'memorized_self_assessed'
  | 'needs_revision'
  | 'recently_revised'
  | 'strongly_retained';

export type RecallRating = 'again' | 'hard' | 'good' | 'easy';

export type ExerciseType = 'progressive_hide' | 'cloze' | 'next_verse_rabt';

export type LearningMode = 'learn' | 'listen_repeat' | 'recall' | 'review';

export type BreakpointKey = 'compact_phone' | 'large_phone' | 'tablet_desktop';

export type LocalizedString = {
  ar: string;
  en?: string;
  fr?: string;
};

export interface QuranSourceRecord {
  source_id: string;
  name: string;
  source_url: string;
  license_id: string;
  attribution_text: string;
  commercial_allowed: boolean;
  offline_cache_ok: boolean;
  ai_processing_ok: boolean;
}

export interface QuranEdition {
  edition_id: string;
  riwayah_id: string;
  qiraah_name_ar: string;
  riwayah_name_ar: string;
  riwayah_name_en: string;
  riwayah_name_fr: string;
  counting_school: CountingSchool;
  script_edition: string;
  font_asset_id: string;
  total_verses: number;
  sha256_bundle_hash: string;
  source_id: string;
  is_active: boolean;
}

export interface CanonicalVerse {
  verse_uid: string;
  edition_id: string;
  surah_number: number;
  verse_number: number;
  text_uthmani: string;
  search_normalized: string;
  juz_number: number | null;
  mushaf_page: number | null;
  sha256_verse_hash: string;
}

export interface VerseEditionAlignment {
  alignment_id: string;
  surah_number: number;
  from_edition_id: string;
  from_start_verse: number;
  from_end_verse: number;
  to_edition_id: string;
  to_start_verse: number;
  to_end_verse: number;
  cardinality: '1:1' | '1:N' | 'N:1' | 'M:N';
}

export interface AudioEdition {
  audio_edition_id: string;
  reciter_id: string;
  reciter_name_ar: string;
  reciter_name_en: string;
  edition_id: string;
  source_id: string;
  base_url: string;
  bitrate_kbps: number;
  format: 'mp3' | 'aac' | 'opus' | 'm4a';
  segmentation_mode: 'per_verse' | 'surah_with_timings';
  bismillah_policy: string;
  boundary_audit_ok: boolean;
  offline_allowed: boolean;
  audit_notes?: string;
}

export interface EditionVerseRange {
  start_verse: number;
  end_verse: number;
}

export interface SourceCitation {
  source_id: string;
  reference_locator: string;
  citation_kind:
    | 'thematic_summary'
    | 'linguistic_note'
    | 'historical_context'
    | 'relationship_basis';
}

export interface MapNode {
  node_id: string;
  parent_node_id: string | null;
  node_type: NodeType;
  order_index: number;
  layout_preset: LayoutPreset;
  title_i18n: LocalizedString;
  hint_i18n?: LocalizedString;
  color_token: ThematicColorToken;
  icon_key?: string;
  complexity_min: ComplexityLevel;
  edition_ranges: Record<string, EditionVerseRange>;
  source_citations: SourceCitation[];
  is_editorial_hypothesis: boolean;
}

export interface ClauseProjection {
  projection_id: string;
  node_id: string;
  canonical_verse_uid: string;
  edition_id: string;
  surah_number: number;
  verse_number: number;
  start_codepoint: number;
  end_codepoint: number;
  display_role: 'stem_hub' | 'branch_tail' | 'standalone_full';
  order_in_verse: number;
}

export interface MapEdge {
  edge_id: string;
  from_node_id: string;
  to_node_id: string;
  relationship_type: SemanticRelationshipType;
  label_i18n: LocalizedString;
  rationale_i18n?: LocalizedString;
  source_citations: SourceCitation[];
  is_editorial_hypothesis: boolean;
}

export interface PositionedNode {
  node_id: string;
  x: number;
  y: number;
  width: number;
  height: number;
}

export interface PositionedEdge {
  edge_id: string;
  points: Array<{ x: number; y: number }>;
}

export interface PrecomputedLayout {
  width: number;
  height: number;
  nodes: PositionedNode[];
  edges: PositionedEdge[];
}

export interface MindMapDocument {
  schema_version: '1.0.0';
  surah_number: number;
  surah_name_ar: string;
  surah_name_en: string;
  surah_name_fr: string;
  revelation_place: 'makkah' | 'madinah';
  map_version: string;
  status: ReviewStatus;
  edition_bindings: Array<{
    edition_id: string;
    expected_verse_count: number;
    sha256_surah_hash: string;
  }>;
  nodes: MapNode[];
  clause_projections: ClauseProjection[];
  edges: MapEdge[];
  precomputed_layouts: Record<BreakpointKey, PrecomputedLayout>;
  bound_audio_edition_ids?: string[];
}

export interface ValidatorCheckResult {
  code:
    | 'V-01'
    | 'V-02'
    | 'V-03'
    | 'V-04'
    | 'V-05'
    | 'V-06'
    | 'V-07'
    | 'V-08'
    | 'V-09'
    | 'V-10'
    | 'V-11'
    | 'V-12'
    | 'V-13'
    | 'V-14';
  name: string;
  passed: boolean;
  details: string[];
}

export interface ValidationReport {
  validator_version: string;
  map_version: string;
  overall_pass: boolean;
  executed_at: string;
  checks: ValidatorCheckResult[];
}

export interface AiReviewIssue {
  code: string;
  severity: 'critical' | 'high' | 'medium' | 'low';
  target_id: string;
  description_ar: string;
  description_en: string;
  source_ref?: string;
  suggested_correction: string;
}

export interface AiReviewReport {
  report_id: string;
  stage: 'proposal' | 'independent_review' | 'adversarial_review';
  provider: string;
  model_id: string;
  prompt_version: string;
  source_bundle_hash: string;
  overall_status: 'pass' | 'pass_with_warnings' | 'fail';
  issues: AiReviewIssue[];
  created_at: string;
}

export interface FsrsCardState {
  target_kind: 'section' | 'edge_rabt';
  target_id: string;
  stability: number;
  difficulty: number;
  reps: number;
  lapses: number;
  state: 'new' | 'learning' | 'review' | 'relearning';
  due_at: string;
  last_review_at: string | null;
}

export interface SectionProgressRecord {
  surah_number: number;
  node_id: string;
  edition_id: string;
  mastery_status: MasteryStatus;
  self_assessed_score: number | null;
  objective_accuracy_avg: number | null;
  objective_attempts_count: number;
  last_practiced_at: string | null;
  updated_at: string;
}

export interface SyncOutboxEvent {
  event_id: string;
  entity_type: 'settings' | 'session' | 'attempt' | 'mistake' | 'progress' | 'schedule';
  operation: 'upsert' | 'insert';
  payload: Record<string, unknown>;
  created_at: string;
  retry_count: number;
  synced_at: string | null;
}

export interface AudioResolutionResult {
  status: 'available' | 'unavailable_no_fallback';
  edition_id: string;
  audio_edition: AudioEdition | null;
  reason_key:
    | 'AUDIO_READY'
    | 'AUDIO_NO_MATCHING_RIWAYA'
    | 'AUDIO_BOUNDARY_AUDIT_PENDING';
}

export interface EditionAvailabilityResult {
  edition_id: string;
  text_ready: boolean;
  font_ready: boolean;
  map_aligned: boolean;
  audio: AudioResolutionResult;
}
