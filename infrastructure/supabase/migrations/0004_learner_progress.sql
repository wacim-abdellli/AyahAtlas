-- 0004_learner_progress.sql
-- Domain D: learner_progress (Private Per-User, Offline-Synced via Idempotent Outbox)
CREATE SCHEMA IF NOT EXISTS learner_progress;

CREATE TABLE learner_progress.users (
  user_id              UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  role                 TEXT NOT NULL DEFAULT 'learner' CHECK (role IN ('learner','parent','editor','owner','qualified_scholar','super_admin')),
  age_band             TEXT NOT NULL DEFAULT 'adult' CHECK (age_band IN ('adult','minor_parent_managed')),
  created_at           TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE learner_progress.user_settings (
  user_id              UUID PRIMARY KEY REFERENCES learner_progress.users(user_id) ON DELETE CASCADE,
  active_edition_id    TEXT NOT NULL REFERENCES canonical.quran_editions(edition_id),
  preferred_reciter_id TEXT REFERENCES canonical.reciters(reciter_id),
  ui_locale            TEXT NOT NULL DEFAULT 'ar' CHECK (ui_locale IN ('ar','en','fr')),
  complexity           TEXT NOT NULL DEFAULT 'standard' CHECK (complexity IN ('simple','standard','advanced')),
  theme                TEXT NOT NULL DEFAULT 'system' CHECK (theme IN ('light','dark','system')),
  quran_font_scale     NUMERIC(3,2) NOT NULL DEFAULT 1.00 CHECK (quran_font_scale BETWEEN 0.80 AND 1.50),
  daily_minutes        SMALLINT NOT NULL DEFAULT 10 CHECK (daily_minutes BETWEEN 3 AND 120),
  parental_gate_enabled BOOLEAN NOT NULL DEFAULT FALSE,
  updated_at           TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE learner_progress.learning_goals (
  goal_id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id              UUID NOT NULL REFERENCES learner_progress.users(user_id) ON DELETE CASCADE,
  surah_number         SMALLINT NOT NULL REFERENCES canonical.surahs(surah_number),
  pace_type            TEXT NOT NULL DEFAULT 'steady' CHECK (pace_type IN ('gentle','steady','intensive')),
  created_at           TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE learner_progress.section_progress (
  user_id              UUID NOT NULL REFERENCES learner_progress.users(user_id) ON DELETE CASCADE,
  map_id               UUID NOT NULL REFERENCES content_maps.mind_maps(map_id),
  node_id              TEXT NOT NULL,
  edition_id           TEXT NOT NULL REFERENCES canonical.quran_editions(edition_id),
  mastery_status       TEXT NOT NULL DEFAULT 'not_started' CHECK (mastery_status IN (
    'not_started',
    'currently_learning',
    'memorized_self_assessed',
    'needs_revision',
    'recently_revised',
    'strongly_retained'
  )),
  self_assessed_score  NUMERIC(3,2),
  objective_accuracy_avg NUMERIC(4,3),
  objective_attempts_count INT NOT NULL DEFAULT 0,
  last_practiced_at    TIMESTAMPTZ,
  updated_at           TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY (user_id, map_id, node_id, edition_id)
);

CREATE TABLE learner_progress.learning_sessions (
  session_id           UUID PRIMARY KEY,
  user_id              UUID NOT NULL REFERENCES learner_progress.users(user_id) ON DELETE CASCADE,
  edition_id           TEXT NOT NULL REFERENCES canonical.quran_editions(edition_id),
  surah_number         SMALLINT NOT NULL REFERENCES canonical.surahs(surah_number),
  mode                 TEXT NOT NULL CHECK (mode IN ('learn','listen_repeat','recall','review')),
  started_at           TIMESTAMPTZ NOT NULL,
  ended_at             TIMESTAMPTZ,
  duration_sec         INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE learner_progress.exercise_attempts (
  attempt_id           UUID PRIMARY KEY, -- Client UUID idempotency key!
  session_id           UUID NOT NULL REFERENCES learner_progress.learning_sessions(session_id) ON DELETE CASCADE,
  user_id              UUID NOT NULL REFERENCES learner_progress.users(user_id) ON DELETE CASCADE,
  node_id              TEXT NOT NULL,
  exercise_type        TEXT NOT NULL CHECK (exercise_type IN ('progressive_hide','cloze','next_verse_rabt')),
  peek_count           SMALLINT NOT NULL DEFAULT 0,
  error_count          SMALLINT NOT NULL DEFAULT 0,
  accuracy_ratio       NUMERIC(4,3) NOT NULL CHECK (accuracy_ratio BETWEEN 0 AND 1),
  rating               TEXT NOT NULL CHECK (rating IN ('again','hard','good','easy')),
  created_at           TIMESTAMPTZ NOT NULL
);

CREATE INDEX idx_exercise_attempts_user_time
  ON learner_progress.exercise_attempts (user_id, created_at DESC);

CREATE TABLE learner_progress.mistake_records (
  mistake_id           UUID PRIMARY KEY,
  attempt_id           UUID NOT NULL REFERENCES learner_progress.exercise_attempts(attempt_id) ON DELETE CASCADE,
  user_id              UUID NOT NULL REFERENCES learner_progress.users(user_id) ON DELETE CASCADE,
  target_ref           TEXT NOT NULL,
  mistake_kind         TEXT NOT NULL,
  created_at           TIMESTAMPTZ NOT NULL
);

CREATE TABLE learner_progress.revision_schedules (
  schedule_id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id              UUID NOT NULL REFERENCES learner_progress.users(user_id) ON DELETE CASCADE,
  target_kind          TEXT NOT NULL CHECK (target_kind IN ('section','edge_rabt')),
  target_id            TEXT NOT NULL,
  stability            DOUBLE PRECISION NOT NULL DEFAULT 0,
  difficulty           DOUBLE PRECISION NOT NULL DEFAULT 5.0,
  reps                 INTEGER NOT NULL DEFAULT 0,
  lapses               INTEGER NOT NULL DEFAULT 0,
  state                TEXT NOT NULL DEFAULT 'new' CHECK (state IN ('new','learning','review','relearning')),
  due_at               TIMESTAMPTZ NOT NULL,
  last_review_at       TIMESTAMPTZ,
  updated_at           TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (user_id, target_kind, target_id)
);

CREATE INDEX idx_revision_schedules_due
  ON learner_progress.revision_schedules (user_id, due_at);

CREATE TABLE learner_progress.download_manifests (
  user_id              UUID NOT NULL REFERENCES learner_progress.users(user_id) ON DELETE CASCADE,
  pack_id              TEXT NOT NULL,
  edition_id           TEXT NOT NULL REFERENCES canonical.quran_editions(edition_id),
  version              TEXT NOT NULL,
  size_bytes           BIGINT NOT NULL,
  downloaded_at        TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY (user_id, pack_id)
);

CREATE TABLE learner_progress.sync_events_applied (
  event_id             UUID PRIMARY KEY,
  user_id              UUID NOT NULL REFERENCES learner_progress.users(user_id) ON DELETE CASCADE,
  applied_at           TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
