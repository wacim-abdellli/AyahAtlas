-- 0001_canonical.sql
-- Domain A: canonical (STRICTLY IMMUTABLE, READ-ONLY FOR APP/ADMIN/AI)
CREATE SCHEMA IF NOT EXISTS canonical;

CREATE TABLE canonical.quran_sources (
  source_id            TEXT PRIMARY KEY,
  name                 TEXT NOT NULL,
  source_url           TEXT NOT NULL,
  license_id           TEXT NOT NULL,
  attribution_text     TEXT NOT NULL,
  commercial_allowed   BOOLEAN NOT NULL DEFAULT FALSE,
  redistribution_rule  TEXT NOT NULL,
  offline_cache_ok     BOOLEAN NOT NULL DEFAULT FALSE,
  ai_processing_ok     BOOLEAN NOT NULL DEFAULT FALSE,
  verified_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE canonical.qiraat (
  qiraah_id            TEXT PRIMARY KEY,
  name_ar              TEXT NOT NULL,
  name_en              TEXT NOT NULL,
  name_fr              TEXT NOT NULL
);

CREATE TABLE canonical.riwayat (
  riwayah_id           TEXT PRIMARY KEY,
  qiraah_id            TEXT NOT NULL REFERENCES canonical.qiraat(qiraah_id),
  name_ar              TEXT NOT NULL,
  name_en              TEXT NOT NULL,
  name_fr              TEXT NOT NULL,
  counting_school      TEXT NOT NULL CHECK (counting_school IN ('kufi','madani_i','madani_ii','makki','basri','shami'))
);

CREATE TABLE canonical.quran_editions (
  edition_id           TEXT PRIMARY KEY,
  riwayah_id           TEXT NOT NULL REFERENCES canonical.riwayat(riwayah_id),
  source_id            TEXT NOT NULL REFERENCES canonical.quran_sources(source_id),
  original_edition_ref TEXT NOT NULL,
  source_version       TEXT NOT NULL,
  script_edition       TEXT NOT NULL,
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
  revelation_place     TEXT NOT NULL CHECK (revelation_place IN ('makkah','madinah')),
  revelation_order     SMALLINT
);

CREATE TABLE canonical.canonical_verses (
  verse_uid            UUID PRIMARY KEY,
  edition_id           TEXT NOT NULL REFERENCES canonical.quran_editions(edition_id),
  surah_number         SMALLINT NOT NULL REFERENCES canonical.surahs(surah_number),
  verse_number         SMALLINT NOT NULL CHECK (verse_number >= 1),
  text_uthmani         TEXT NOT NULL,
  search_normalized    TEXT NOT NULL,
  juz_number           SMALLINT,
  hizb_quarter         SMALLINT,
  mushaf_page          SMALLINT,
  sha256_verse_hash    CHAR(64) NOT NULL,
  UNIQUE (edition_id, surah_number, verse_number)
);

CREATE INDEX idx_canonical_verses_lookup
  ON canonical.canonical_verses (edition_id, surah_number, verse_number);

CREATE TABLE canonical.verse_edition_alignments (
  alignment_id         UUID PRIMARY KEY,
  surah_number         SMALLINT NOT NULL REFERENCES canonical.surahs(surah_number),
  from_edition_id      TEXT NOT NULL REFERENCES canonical.quran_editions(edition_id),
  from_start_verse     SMALLINT NOT NULL CHECK (from_start_verse >= 1),
  from_end_verse       SMALLINT NOT NULL,
  to_edition_id        TEXT NOT NULL REFERENCES canonical.quran_editions(edition_id),
  to_start_verse       SMALLINT NOT NULL CHECK (to_start_verse >= 1),
  to_end_verse         SMALLINT NOT NULL,
  cardinality          TEXT NOT NULL CHECK (cardinality IN ('1:1','1:N','N:1','M:N')),
  verified_by          TEXT NOT NULL,
  verified_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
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
  offline_allowed      BOOLEAN NOT NULL DEFAULT FALSE,
  audit_notes          TEXT
);

-- Hard immutability triggers blocking UPDATE / DELETE on canonical records
CREATE OR REPLACE FUNCTION canonical.reject_mutation()
RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  RAISE EXCEPTION 'canonical.% is immutable; use controlled versioned import scripts only', TG_TABLE_NAME;
END;
$$;

CREATE TRIGGER trg_immutable_verses
  BEFORE UPDATE OR DELETE ON canonical.canonical_verses
  FOR EACH ROW EXECUTE FUNCTION canonical.reject_mutation();

CREATE TRIGGER trg_immutable_editions
  BEFORE DELETE ON canonical.quran_editions
  FOR EACH ROW EXECUTE FUNCTION canonical.reject_mutation();

CREATE TRIGGER trg_immutable_alignments
  BEFORE UPDATE OR DELETE ON canonical.verse_edition_alignments
  FOR EACH ROW EXECUTE FUNCTION canonical.reject_mutation();
