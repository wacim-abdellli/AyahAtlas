-- 0002_content_maps.sql
-- Domain B: content_maps (Structured Mind Maps & Non-Destructive Clause Projections)
CREATE SCHEMA IF NOT EXISTS content_maps;

CREATE TABLE content_maps.mind_maps (
  map_id               UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  surah_number         SMALLINT NOT NULL UNIQUE REFERENCES canonical.surahs(surah_number),
  slug                 TEXT NOT NULL UNIQUE,
  created_at           TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE content_maps.mind_map_versions (
  map_version_id       UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  map_id               UUID NOT NULL REFERENCES content_maps.mind_maps(map_id),
  semver               TEXT NOT NULL,
  status               TEXT NOT NULL DEFAULT 'draft' CHECK (status IN (
    'draft',
    'ai_analysis_pending',
    'ai_review_failed',
    'awaiting_owner_review',
    'beta_published',
    'awaiting_qualified_review',
    'approved',
    'published',
    'archived',
    'superseded'
  )),
  parent_version_id    UUID REFERENCES content_maps.mind_map_versions(map_version_id),
  layout_json_compact  JSONB NOT NULL DEFAULT '{}'::jsonb,
  layout_json_large    JSONB NOT NULL DEFAULT '{}'::jsonb,
  layout_json_tablet   JSONB NOT NULL DEFAULT '{}'::jsonb,
  created_by           UUID NOT NULL,
  created_at           TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at           TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  locked_at            TIMESTAMPTZ,
  UNIQUE (map_id, semver)
);

CREATE TABLE content_maps.map_edition_bindings (
  map_version_id       UUID NOT NULL REFERENCES content_maps.mind_map_versions(map_version_id) ON DELETE CASCADE,
  edition_id           TEXT NOT NULL REFERENCES canonical.quran_editions(edition_id),
  expected_verse_count SMALLINT NOT NULL CHECK (expected_verse_count >= 3),
  sha256_surah_hash    CHAR(64) NOT NULL,
  PRIMARY KEY (map_version_id, edition_id)
);

CREATE TABLE content_maps.scholarly_sources (
  source_id            TEXT PRIMARY KEY,
  title_ar             TEXT NOT NULL,
  author_ar            TEXT NOT NULL,
  edition_note         TEXT,
  copyright_status     TEXT NOT NULL CHECK (copyright_status IN ('public_domain','licensed','citation_only')),
  allowed_use          TEXT NOT NULL
);

CREATE TABLE content_maps.map_nodes (
  map_version_id       UUID NOT NULL REFERENCES content_maps.mind_map_versions(map_version_id) ON DELETE CASCADE,
  node_id              TEXT NOT NULL,
  parent_node_id       TEXT,
  node_type            TEXT NOT NULL CHECK (node_type IN ('theme','thematic_section','subsection','verse_ref','shared_stem_hub')),
  order_index          SMALLINT NOT NULL,
  layout_preset        TEXT NOT NULL DEFAULT 'layered_vertical_rtl' CHECK (layout_preset IN (
    'layered_vertical_rtl',
    'horizontal_sequence_rtl',
    'two_sided_comparison',
    'hierarchical_tree',
    'radial_hub',
    'nested_thematic_groups',
    'shared_stem_fan'
  )),
  title_i18n           JSONB NOT NULL,
  hint_i18n            JSONB NOT NULL DEFAULT '{}'::jsonb,
  color_token          TEXT NOT NULL,
  icon_key             TEXT,
  complexity_min       TEXT NOT NULL DEFAULT 'simple' CHECK (complexity_min IN ('simple','standard','advanced')),
  edition_ranges       JSONB NOT NULL DEFAULT '{}'::jsonb,
  is_editorial_hypothesis BOOLEAN NOT NULL DEFAULT FALSE,
  PRIMARY KEY (map_version_id, node_id)
);

CREATE INDEX idx_map_nodes_tree
  ON content_maps.map_nodes (map_version_id, parent_node_id, order_index);

-- PD-14: Non-destructive visual clause projections referencing immutable canonical verse offsets
CREATE TABLE content_maps.clause_projections (
  projection_id        UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  map_version_id       UUID NOT NULL REFERENCES content_maps.mind_map_versions(map_version_id) ON DELETE CASCADE,
  node_id              TEXT NOT NULL,
  canonical_verse_uid  UUID NOT NULL REFERENCES canonical.canonical_verses(verse_uid),
  start_codepoint      INTEGER NOT NULL CHECK (start_codepoint >= 0),
  end_codepoint        INTEGER NOT NULL,
  display_role         TEXT NOT NULL CHECK (display_role IN ('stem_hub','branch_tail','standalone_full')),
  order_in_verse       SMALLINT NOT NULL DEFAULT 0,
  CHECK (end_codepoint > start_codepoint),
  FOREIGN KEY (map_version_id, node_id) REFERENCES content_maps.map_nodes(map_version_id, node_id) ON DELETE CASCADE
);

CREATE TABLE content_maps.map_edges (
  map_version_id       UUID NOT NULL REFERENCES content_maps.mind_map_versions(map_version_id) ON DELETE CASCADE,
  edge_id              TEXT NOT NULL,
  from_node_id         TEXT NOT NULL,
  to_node_id           TEXT NOT NULL,
  relationship_type    TEXT NOT NULL CHECK (relationship_type IN (
    'sequential',
    'thematic',
    'parallel',
    'contrast',
    'cause_consequence',
    'chronological',
    'question_answer',
    'intro_conclusion',
    'supporting'
  )),
  label_i18n           JSONB NOT NULL,
  rationale_i18n       JSONB NOT NULL DEFAULT '{}'::jsonb,
  is_editorial_hypothesis BOOLEAN NOT NULL DEFAULT FALSE,
  PRIMARY KEY (map_version_id, edge_id),
  FOREIGN KEY (map_version_id, from_node_id) REFERENCES content_maps.map_nodes(map_version_id, node_id) ON DELETE CASCADE,
  FOREIGN KEY (map_version_id, to_node_id) REFERENCES content_maps.map_nodes(map_version_id, node_id) ON DELETE CASCADE
);

CREATE TABLE content_maps.node_citations (
  citation_id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  map_version_id       UUID NOT NULL REFERENCES content_maps.mind_map_versions(map_version_id) ON DELETE CASCADE,
  target_kind          TEXT NOT NULL CHECK (target_kind IN ('node','edge')),
  target_id            TEXT NOT NULL,
  source_id            TEXT NOT NULL REFERENCES content_maps.scholarly_sources(source_id),
  reference_locator    TEXT NOT NULL,
  citation_kind        TEXT NOT NULL CHECK (citation_kind IN ('thematic_summary','linguistic_note','historical_context','relationship_basis'))
);
