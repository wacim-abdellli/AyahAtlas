-- 0005_rls_and_gates.sql
-- Least-privilege Row-Level Security across all 4 domains

-- Helper function reading role strictly from protected users table
CREATE OR REPLACE FUNCTION learner_progress.current_role()
RETURNS TEXT LANGUAGE sql STABLE SECURITY DEFINER AS $$
  SELECT role FROM learner_progress.users WHERE user_id = auth.uid();
$$;

-- Domain A: canonical (read-only for everyone; writes via service role import scripts only)
ALTER TABLE canonical.quran_sources ENABLE ROW LEVEL SECURITY;
ALTER TABLE canonical.qiraat ENABLE ROW LEVEL SECURITY;
ALTER TABLE canonical.riwayat ENABLE ROW LEVEL SECURITY;
ALTER TABLE canonical.quran_editions ENABLE ROW LEVEL SECURITY;
ALTER TABLE canonical.surahs ENABLE ROW LEVEL SECURITY;
ALTER TABLE canonical.canonical_verses ENABLE ROW LEVEL SECURITY;
ALTER TABLE canonical.verse_edition_alignments ENABLE ROW LEVEL SECURITY;
ALTER TABLE canonical.reciters ENABLE ROW LEVEL SECURITY;
ALTER TABLE canonical.audio_editions ENABLE ROW LEVEL SECURITY;

CREATE POLICY canonical_public_read_sources ON canonical.quran_sources FOR SELECT USING (TRUE);
CREATE POLICY canonical_public_read_qiraat ON canonical.qiraat FOR SELECT USING (TRUE);
CREATE POLICY canonical_public_read_riwayat ON canonical.riwayat FOR SELECT USING (TRUE);
CREATE POLICY canonical_public_read_editions ON canonical.quran_editions FOR SELECT USING (TRUE);
CREATE POLICY canonical_public_read_surahs ON canonical.surahs FOR SELECT USING (TRUE);
CREATE POLICY canonical_public_read_verses ON canonical.canonical_verses FOR SELECT USING (TRUE);
CREATE POLICY canonical_public_read_alignments ON canonical.verse_edition_alignments FOR SELECT USING (TRUE);
CREATE POLICY canonical_public_read_reciters ON canonical.reciters FOR SELECT USING (TRUE);
CREATE POLICY canonical_public_read_audio ON canonical.audio_editions FOR SELECT USING (TRUE);

-- Domain B: content_maps (public reads beta_published/published ONLY; editors write drafts ONLY)
ALTER TABLE content_maps.mind_maps ENABLE ROW LEVEL SECURITY;
ALTER TABLE content_maps.mind_map_versions ENABLE ROW LEVEL SECURITY;
ALTER TABLE content_maps.map_edition_bindings ENABLE ROW LEVEL SECURITY;
ALTER TABLE content_maps.map_nodes ENABLE ROW LEVEL SECURITY;
ALTER TABLE content_maps.clause_projections ENABLE ROW LEVEL SECURITY;
ALTER TABLE content_maps.map_edges ENABLE ROW LEVEL SECURITY;
ALTER TABLE content_maps.scholarly_sources ENABLE ROW LEVEL SECURITY;
ALTER TABLE content_maps.node_citations ENABLE ROW LEVEL SECURITY;

CREATE POLICY maps_public_read ON content_maps.mind_maps FOR SELECT USING (TRUE);
CREATE POLICY sources_public_read ON content_maps.scholarly_sources FOR SELECT USING (TRUE);

CREATE POLICY map_versions_read ON content_maps.mind_map_versions FOR SELECT USING (
  status IN ('beta_published','published')
  OR learner_progress.current_role() IN ('editor','owner','qualified_scholar','super_admin')
);

CREATE POLICY map_versions_editor_write ON content_maps.mind_map_versions FOR INSERT WITH CHECK (
  learner_progress.current_role() IN ('editor','owner','super_admin') AND status = 'draft'
);

CREATE POLICY map_versions_editor_update ON content_maps.mind_map_versions FOR UPDATE USING (
  (learner_progress.current_role() IN ('editor','owner') AND status = 'draft')
  OR learner_progress.current_role() IN ('owner','super_admin')
);

-- Domain C: governance_ai (strictly internal roles)
ALTER TABLE governance_ai.validation_runs ENABLE ROW LEVEL SECURITY;
ALTER TABLE governance_ai.ai_generation_jobs ENABLE ROW LEVEL SECURITY;
ALTER TABLE governance_ai.ai_review_reports ENABLE ROW LEVEL SECURITY;
ALTER TABLE governance_ai.human_review_records ENABLE ROW LEVEL SECURITY;
ALTER TABLE governance_ai.publication_history ENABLE ROW LEVEL SECURITY;

CREATE POLICY gov_staff_read_val ON governance_ai.validation_runs FOR SELECT
  USING (learner_progress.current_role() IN ('editor','owner','qualified_scholar','super_admin'));
CREATE POLICY gov_staff_read_jobs ON governance_ai.ai_generation_jobs FOR SELECT
  USING (learner_progress.current_role() IN ('editor','owner','qualified_scholar','super_admin'));
CREATE POLICY gov_staff_read_reports ON governance_ai.ai_review_reports FOR SELECT
  USING (learner_progress.current_role() IN ('editor','owner','qualified_scholar','super_admin'));
CREATE POLICY gov_staff_read_reviews ON governance_ai.human_review_records FOR SELECT
  USING (learner_progress.current_role() IN ('editor','owner','qualified_scholar','super_admin'));
CREATE POLICY gov_staff_read_pub ON governance_ai.publication_history FOR SELECT
  USING (learner_progress.current_role() IN ('editor','owner','qualified_scholar','super_admin'));

CREATE POLICY gov_review_insert ON governance_ai.human_review_records FOR INSERT WITH CHECK (
  (reviewer_role = 'owner' AND learner_progress.current_role() IN ('owner','super_admin'))
  OR (reviewer_role = 'qualified_scholar' AND learner_progress.current_role() = 'qualified_scholar')
);

-- Domain D: learner_progress (strictly own rows only)
ALTER TABLE learner_progress.users ENABLE ROW LEVEL SECURITY;
ALTER TABLE learner_progress.user_settings ENABLE ROW LEVEL SECURITY;
ALTER TABLE learner_progress.learning_goals ENABLE ROW LEVEL SECURITY;
ALTER TABLE learner_progress.section_progress ENABLE ROW LEVEL SECURITY;
ALTER TABLE learner_progress.learning_sessions ENABLE ROW LEVEL SECURITY;
ALTER TABLE learner_progress.exercise_attempts ENABLE ROW LEVEL SECURITY;
ALTER TABLE learner_progress.mistake_records ENABLE ROW LEVEL SECURITY;
ALTER TABLE learner_progress.revision_schedules ENABLE ROW LEVEL SECURITY;
ALTER TABLE learner_progress.download_manifests ENABLE ROW LEVEL SECURITY;
ALTER TABLE learner_progress.sync_events_applied ENABLE ROW LEVEL SECURITY;

CREATE POLICY lp_users_own ON learner_progress.users FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY lp_settings_own ON learner_progress.user_settings FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
CREATE POLICY lp_goals_own ON learner_progress.learning_goals FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
CREATE POLICY lp_progress_own ON learner_progress.section_progress FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
CREATE POLICY lp_sessions_own ON learner_progress.learning_sessions FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
CREATE POLICY lp_attempts_own ON learner_progress.exercise_attempts FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
CREATE POLICY lp_mistakes_own ON learner_progress.mistake_records FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
CREATE POLICY lp_schedules_own ON learner_progress.revision_schedules FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
CREATE POLICY lp_downloads_own ON learner_progress.download_manifests FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
CREATE POLICY lp_sync_own ON learner_progress.sync_events_applied FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
