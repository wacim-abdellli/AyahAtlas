-- 0003_governance_ai.sql
-- Domain C: governance_ai (Immutable Audit Trail & Hard Publication Gates)
CREATE SCHEMA IF NOT EXISTS governance_ai;

CREATE TABLE governance_ai.validation_runs (
  run_id               UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  map_version_id       UUID NOT NULL REFERENCES content_maps.mind_map_versions(map_version_id),
  validator_version    TEXT NOT NULL,
  overall_pass         BOOLEAN NOT NULL,
  checks_json          JSONB NOT NULL,
  executed_by          UUID,
  executed_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE governance_ai.ai_generation_jobs (
  job_id               UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  map_version_id       UUID NOT NULL REFERENCES content_maps.mind_map_versions(map_version_id),
  stage                TEXT NOT NULL CHECK (stage IN ('proposal','independent_review','adversarial_review')),
  provider             TEXT NOT NULL,
  model_id             TEXT NOT NULL,
  prompt_version       TEXT NOT NULL,
  source_bundle_hash   CHAR(64) NOT NULL,
  status               TEXT NOT NULL CHECK (status IN ('queued','running','completed','failed')),
  token_usage          INTEGER DEFAULT 0,
  cost_usd             NUMERIC(10, 5) DEFAULT 0,
  started_at           TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  completed_at         TIMESTAMPTZ
);

CREATE TABLE governance_ai.ai_review_reports (
  report_id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  job_id               UUID NOT NULL REFERENCES governance_ai.ai_generation_jobs(job_id),
  map_version_id       UUID NOT NULL REFERENCES content_maps.mind_map_versions(map_version_id),
  overall_status       TEXT NOT NULL CHECK (overall_status IN ('pass','pass_with_warnings','fail')),
  issues_json          JSONB NOT NULL DEFAULT '[]'::jsonb,
  unresolved_critical_count INTEGER NOT NULL DEFAULT 0,
  created_at           TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE governance_ai.human_review_records (
  review_id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  map_version_id       UUID NOT NULL REFERENCES content_maps.mind_map_versions(map_version_id),
  reviewer_user_id     UUID NOT NULL,
  reviewer_role        TEXT NOT NULL CHECK (reviewer_role IN ('owner','qualified_scholar')),
  decision             TEXT NOT NULL CHECK (decision IN ('approve_beta','request_changes','reject','approve_public')),
  credential_ref       TEXT,
  notes                TEXT NOT NULL DEFAULT '',
  signed_at            TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE governance_ai.publication_history (
  pub_id               UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  map_version_id       UUID NOT NULL REFERENCES content_maps.mind_map_versions(map_version_id),
  from_status          TEXT NOT NULL,
  to_status            TEXT NOT NULL,
  actor_id             UUID NOT NULL,
  reason               TEXT NOT NULL DEFAULT '',
  created_at           TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- HARD PUBLICATION GATE (R-12 / CD-03 / CD-12)
-- Blocks status='published' unless deterministic validation passed AND zero unresolved critical AI issues
-- AND owner approval exists AND qualified_scholar approve_public record exists!
CREATE OR REPLACE FUNCTION governance_ai.enforce_publication_gate()
RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE
  v_pass BOOLEAN;
  v_unresolved INT;
  v_owner_ok BOOLEAN;
  v_scholar_ok BOOLEAN;
BEGIN
  IF NEW.status = 'published' AND OLD.status IS DISTINCT FROM 'published' THEN
    SELECT overall_pass INTO v_pass
    FROM governance_ai.validation_runs
    WHERE map_version_id = NEW.map_version_id
    ORDER BY executed_at DESC LIMIT 1;

    IF COALESCE(v_pass, FALSE) = FALSE THEN
      RAISE EXCEPTION 'Cannot publish: latest deterministic validation run did not pass';
    END IF;

    SELECT COALESCE(SUM(unresolved_critical_count), 0) INTO v_unresolved
    FROM governance_ai.ai_review_reports
    WHERE map_version_id = NEW.map_version_id;

    IF v_unresolved > 0 THEN
      RAISE EXCEPTION 'Cannot publish: % unresolved critical/high AI findings remain', v_unresolved;
    END IF;

    SELECT EXISTS (
      SELECT 1 FROM governance_ai.human_review_records
      WHERE map_version_id = NEW.map_version_id AND reviewer_role = 'owner'
        AND decision IN ('approve_beta','approve_public')
    ) INTO v_owner_ok;

    SELECT EXISTS (
      SELECT 1 FROM governance_ai.human_review_records
      WHERE map_version_id = NEW.map_version_id AND reviewer_role = 'qualified_scholar'
        AND decision = 'approve_public'
    ) INTO v_scholar_ok;

    IF NOT (v_owner_ok AND v_scholar_ok) THEN
      RAISE EXCEPTION 'Cannot publish: requires BOTH owner review and qualified_scholar approve_public sign-off (use beta_published for closed beta)';
    END IF;

    NEW.locked_at := NOW();
  END IF;
  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_require_scholar_for_publish
  BEFORE UPDATE OF status ON content_maps.mind_map_versions
  FOR EACH ROW EXECUTE FUNCTION governance_ai.enforce_publication_gate();
