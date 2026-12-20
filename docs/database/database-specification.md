# AyahAtlas — Database Specification (PostgreSQL + Offline SQLite)

> **Phase:** Phase 4 Deliverable (Covers Part 20 Doc #21 & Part 16)  
> **Last Updated:** `2026-12-20`  
> **Core Rule:** Strict separation across **4 independent data domains**: `canonical`, `content_maps`, `governance_ai`, and `learner_progress`.

---

## 1. Conceptual Entity-Relationship Diagram (4 Domains)

```mermaid
erDiagram
    QURAN_SOURCES ||--o{ QURAN_EDITIONS : supplies
    QIRAAT ||--o{ RIWAYAT : has
    RIWAYAT ||--o{ QURAN_EDITIONS : defines
    QURAN_EDITIONS ||--o{ CANONICAL_VERSES : contains
    SURAHS ||--o{ CANONICAL_VERSES : groups
    QURAN_EDITIONS ||--o{ AUDIO_EDITIONS : aligns_to
    RECITERS ||--o{ AUDIO_EDITIONS : records
    CANONICAL_VERSES ||--o{ VERSE_EDITION_ALIGNMENTS : maps_span

    SURAHS ||--o{ MIND_MAPS : organizes
    MIND_MAPS ||--o{ MIND_MAP_VERSIONS : versions
    MIND_MAP_VERSIONS ||--o{ MAP_EDITION_BINDINGS : binds
    QURAN_EDITIONS ||--o{ MAP_EDITION_BINDINGS : targeted
    MIND_MAP_VERSIONS ||--o{ MAP_NODES : owns
    MIND_MAP_VERSIONS ||--o{ CLAUSE_PROJECTIONS : projects
    MIND_MAP_VERSIONS ||--o{ MAP_EDGES : links
    SCHOLARLY_SOURCES ||--o{ NODE_CITATIONS : grounds
    MAP_NODES ||--o{ NODE_CITATIONS : cites

    MIND_MAP_VERSIONS ||--o{ VALIDATION_RUNS : validated_by
    MIND_MAP_VERSIONS ||--o{ AI_REVIEW_REPORTS : reviewed_by
    MIND_MAP_VERSIONS ||--o{ HUMAN_REVIEW_RECORDS : approved_by
    MIND_MAP_VERSIONS ||--o{ PUBLICATION_HISTORY : logged_in

    USERS ||--|| USER_SETTINGS : configures
    USERS ||--o{ LEARNING_GOALS : sets
    USERS ||--o{ SECTION_PROGRESS : tracks
    USERS ||--o{ LEARNING_SESSIONS : logs
    LEARNING_SESSIONS ||--o{ EXERCISE_ATTEMPTS : records
    EXERCISE_ATTEMPTS ||--o{ MISTAKE_RECORDS : flags
    USERS ||--o{ REVISION_SCHEDULES : scheduled
    USERS ||--o{ DOWNLOAD_MANIFESTS : caches
```

---

## 2. Core PostgreSQL Schema Blueprint (Normalized, Key Tables)

### Domain A: `canonical` *(Strictly Immutable — Read-Only for App/Admin/AI)*

```sql
CREATE SCHEMA canonical;

CREATE TABLE canonical.quran_sources (
  source_id            TEXT PRIMARY KEY,              -- e.g. 'kfgqpc-official', 'tanzil-net'
  name                 TEXT NOT NULL,
  source_url           TEXT NOT NULL,
  license_id           TEXT NOT NULL,
  attribution_text     TEXT NOT NULL,
  commercial_allowed   BOOLEAN NOT NULL DEFAULT FALSE,
  redistribution_rule  TEXT NOT NULL,
  offline_cache_ok     BOOLEAN NOT NULL DEFAULT FALSE,
  ai_processing_ok     BOOLEAN NOT NULL DEFAULT FALSE,
  verified_at          TIMESTAMPTZ NOT NULL
);

CREATE TABLE canonical.qiraat (
  qiraah_id            TEXT PRIMARY KEY,              -- 'asim', 'nafi'
  name_ar              TEXT NOT NULL,
  name_en              TEXT NOT NULL,
  name_fr              TEXT NOT NULL
);

CREATE TABLE canonical.riwayat (
  riwayah_id           TEXT PRIMARY KEY,              -- 'hafs-an-asim', 'warsh-an-nafi-azraq'
  qiraah_id            TEXT NOT NULL REFERENCES canonical.qiraat(qiraah_id),
  name_ar              TEXT NOT NULL,
  name_en              TEXT NOT NULL,
  name_fr              TEXT NOT NULL,
  counting_school      TEXT NOT NULL                  -- 'kufi', 'madani_ii'
);

CREATE TABLE canonical.quran_editions (
  edition_id           TEXT PRIMARY KEY,              -- 'kfgqpc-hafs-kufi-v1'
  riwayah_id           TEXT NOT NULL REFERENCES canonical.riwayat(riwayah_id),
  source_id            TEXT NOT NULL REFERENCES canonical.quran_sources(source_id),
  original_edition_ref TEXT NOT NULL,
  source_version       TEXT NOT NULL,
  script_edition       TEXT NOT NULL,                 -- 'uthmani_hafs', 'uthmani_warsh'
  font_asset_id        TEXT NOT NULL,
  total_verses         INTEGER NOT NULL CHECK (total_verses > 6000),
  sha256_bundle_hash   CHAR(64) NOT NULL,
  imported_at          TIMESTAMPTZ NOT NULL,
  verification_method  TEXT NOT NULL,
  is_active            BOOLEAN NOT NULL DEFAULT FALSE
);

CREATE TABLE canonical.surahs (
  surah_number         SMALLINT PRIMARY KEY CHECK (surah_number BETWEEN 1 AND 114),
  name_ar              TEXT NOT NULL,
  name_en              TEXT NOT NULL,
  name_fr              TEXT NOT NULL,
  revelation_place     TEXT NOT NULL CHECK (revelation_place IN ('makkah', 'madinah')),
  revelation_order     SMALLINT
);

CREATE TABLE canonical.canonical_verses (
  verse_uid            UUID PRIMARY KEY,
  edition_id           TEXT NOT NULL REFERENCES canonical.quran_editions(edition_id),
  surah_number         SMALLINT NOT NULL REFERENCES canonical.surahs(surah_number),
  verse_number         SMALLINT NOT NULL CHECK (verse_number >= 1),
  text_uthmani         TEXT NOT NULL,                 -- IMMUTABLE RAW CANONICAL TEXT
  search_normalized    TEXT NOT NULL,                 -- Derived search column only
  juz_number           SMALLINT,
  hizb_quarter         SMALLINT,
  mushaf_page          SMALLINT,
  sha256_verse_hash    CHAR(64) NOT NULL,
  UNIQUE (edition_id, surah_number, verse_number)
);

CREATE TABLE canonical.verse_edition_alignments (
  alignment_id         UUID PRIMARY KEY,
  surah_number         SMALLINT NOT NULL REFERENCES canonical.surahs(surah_number),
  from_edition_id      TEXT NOT NULL REFERENCES canonical.quran_editions(edition_id),
  from_start_verse     SMALLINT NOT NULL,
  from_end_verse       SMALLINT NOT NULL,
  to_edition_id        TEXT NOT NULL REFERENCES canonical.quran_editions(edition_id),
  to_start_verse       SMALLINT NOT NULL,
  to_end_verse         SMALLINT NOT NULL,
  cardinality          TEXT NOT NULL CHECK (cardinality IN ('1:1','1:N','N:1','M:N')),
  verified_by          TEXT NOT NULL,
  CHECK (from_start_verse <= from_end_verse AND to_start_verse <= to_end_verse)
);

CREATE TABLE canonical.reciters (
  reciter_id           TEXT PRIMARY KEY,
  name_ar              TEXT NOT NULL,
  name_en              TEXT NOT NULL,
  name_fr              TEXT NOT NULL
);

CREATE TABLE canonical.audio_editions (
  audio_edition_id     TEXT PRIMARY KEY,
  reciter_id           TEXT NOT NULL REFERENCES canonical.reciters(reciter_id),
  edition_id           TEXT NOT NULL REFERENCES canonical.quran_editions(edition_id),
  source_id            TEXT NOT NULL REFERENCES canonical.quran_sources(source_id),
  bitrate_kbps         SMALLINT,
  format               TEXT NOT NULL CHECK (format IN ('mp3','aac','opus','m4a')),
  segmentation_mode    TEXT NOT NULL CHECK (segmentation_mode IN ('per_verse','surah_with_timings')),
  bismillah_policy     TEXT NOT NULL,
  boundary_audit_ok    BOOLEAN NOT NULL DEFAULT FALSE,
  offline_allowed      BOOLEAN NOT NULL DEFAULT FALSE
);

-- Hard immutability trigger blocking UPDATE/DELETE on canonical_verses
CREATE FUNCTION canonical.reject_mutation() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  RAISE EXCEPTION 'canonical schema is immutable; use controlled versioned import only';
END; $$;

CREATE TRIGGER trg_immutable_verses
  BEFORE UPDATE OR DELETE ON canonical.canonical_verses
  FOR EACH ROW EXECUTE FUNCTION canonical.reject_mutation();
```

### Domain B: `content_maps` *(Structured Mind Maps & Non-Destructive Projections)*

- `mind_maps (map_id PK, surah_number UNIQUE FK, slug, created_at)`
- `mind_map_versions (map_version_id PK, map_id FK, semver, status CHECK (10 enum values), parent_version_id, layout_json_compact, layout_json_large, layout_json_tablet, created_by, created_at, locked_at)`
- `map_edition_bindings (map_version_id FK, edition_id FK, expected_verse_count, PRIMARY KEY)`
- `map_nodes (node_id, map_version_id, parent_node_id, node_type ['theme','thematic_section','subsection','verse_ref','shared_stem_hub'], order_index, layout_preset, title_i18n JSONB, hint_i18n JSONB, color_token, icon_key, complexity_min, edition_ranges JSONB, is_editorial_hypothesis BOOL)`
- `clause_projections (projection_id PK, map_version_id FK, node_id FK, canonical_verse_uid FK, start_codepoint INT, end_codepoint INT, display_role ['stem_hub','branch_tail','standalone_full'], order_in_verse SMALLINT)`
- `map_edges (edge_id, map_version_id, from_node_id, to_node_id, relationship_type CHECK (9 approved types), label_i18n JSONB, rationale_i18n JSONB, is_editorial_hypothesis BOOL)`
- `scholarly_sources (source_id PK, title_ar, author_ar, edition_note, copyright_status, allowed_use)`
- `node_citations (node_id / edge_id, map_version_id, source_id FK, reference_locator, citation_kind)`

### Domain C: `governance_ai` *(Immutable Audit Trail & Hard Publication Gates)*

- `validation_runs (run_id PK, map_version_id FK, validator_version, overall_pass BOOL, checks_json JSONB, executed_at)`
- `ai_generation_jobs (job_id PK, map_version_id FK, stage, provider, model_id, prompt_version, source_bundle_hash, status, token_usage, cost_usd, started_at, completed_at)`
- `ai_review_reports (report_id PK, job_id FK, map_version_id FK, overall_status, issues_json JSONB, unresolved_count INT)`
- `human_review_records (review_id PK, map_version_id FK, reviewer_user_id FK, reviewer_role ['owner','qualified_scholar'], decision ['approve_beta','request_changes','reject','approve_public'], credential_ref, notes, signed_at)`
- `publication_history (pub_id PK, map_version_id FK, from_status, to_status, actor_id, reason, created_at)`
- **Hard Database Gate (`R-12`):** Trigger `trg_require_scholar_for_publish` rejects `UPDATE content_maps.mind_map_versions SET status = 'published'` unless **both**: (1) latest `validation_runs.overall_pass = true`, (2) zero unresolved critical/high AI findings, (3) `owner` review exists, and (4) `qualified_scholar` `approve_public` record exists.

### Domain D: `learner_progress` *(Private Per-User, Offline-Synced)*

- `users (user_id PK, email, role ['learner','parent','editor','owner','qualified_scholar','super_admin'], age_band ['adult','minor_parent_managed'], created_at)`
- `user_settings (user_id PK, active_edition_id, preferred_reciter_id, ui_locale ['ar','en','fr'], complexity ['simple','standard','advanced'], theme ['light','dark','system'], quran_font_scale, daily_minutes, parental_gate_enabled)`
- `learning_goals (goal_id PK, user_id FK, target_surah, pace_type, created_at)`
- `section_progress (user_id, map_id, node_id, edition_id, mastery_status [6 states], self_assessed_score, objective_accuracy_avg, last_practiced_at, updated_at, PRIMARY KEY)`
- `learning_sessions (session_id UUID PK, user_id FK, edition_id, surah_number, mode ['learn','listen_repeat','recall','review'], started_at, ended_at, duration_sec)`
- `exercise_attempts (attempt_id UUID PK [idempotency], session_id FK, user_id FK, node_id, exercise_type ['progressive_hide','cloze','next_verse_rabt'], peek_count, error_count, accuracy_ratio, rating ['again','hard','good','easy'], created_at)` *(append-only)*
- `mistake_records (mistake_id UUID PK, attempt_id FK, user_id FK, edge_id_or_verse_uid, mistake_kind, created_at)`
- `revision_schedules (schedule_id PK, user_id FK, target_kind ['section','edge_rabt'], target_id, stability DOUBLE, difficulty DOUBLE, reps INT, lapses INT, due_at TIMESTAMPTZ, last_review_at TIMESTAMPTZ, state TEXT)`
- `download_manifests (user_id, pack_id, edition_id, version, size_bytes, downloaded_at)`

---

## 3. Offline SQLite Mirror Schema (`apps/mobile`)

Local `expo-sqlite` mirrors only what the device needs offline:
- `local_editions`, `local_surahs`, `local_verses` (exact copy with `sha256_verse_hash`), `local_alignments`
- `local_maps`, `local_nodes`, `local_clause_projections`, `local_edges`, `local_audio_tracks`
- `local_settings`, `local_section_progress`, `local_sessions`, `local_attempts`, `local_mistakes`, `local_fsrs_schedules`
- **`sync_outbox (event_id UUID PK, entity_type, operation, payload_json, created_at, retry_count, last_error, synced_at)`** — enables guaranteed idempotent delivery once online.

---

## 4. Indexing, Migrations & Backup Strategy

- **Key Indexes:**
  - `canonical_verses (edition_id, surah_number, verse_number)` (unique covering) + GIN trigram index on `search_normalized`.
  - `map_nodes (map_version_id, parent_node_id, order_index)`.
  - `revision_schedules (user_id, due_at)` for instant Today's Work queries.
  - `exercise_attempts (user_id, created_at DESC)` and unique `attempt_id` for idempotent sync.
- **Migrations:** Forward-only versioned SQL migrations in `infrastructure/supabase/migrations/` reviewed in PRs; separate versioned SQLite migration runner (`user_version` pragma) on mobile.
- **Backup & Restore:** Daily encrypted automated PostgreSQL backups (Point-in-Time Recovery enabled before public launch) + quarterly restore drill verifying SHA-256 hashes of `canonical` tables after recovery. User-progress exports available on demand as JSON (`FR-04`).
