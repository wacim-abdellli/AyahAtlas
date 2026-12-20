# AyahAtlas — API Specification

> **Phase:** Phase 4 Deliverable (Covers Part 20 Doc #22)  
> **Last Updated:** `2026-12-20`  
> **Transport:** HTTPS (TLS 1.3), JSON payloads validated identically with shared **Zod** schemas (`packages/validation`).  
> **Base Path:** Supabase Edge Functions / REST (`/v1/...`).

---

## 1. Error Envelope & Conventions

Every API endpoint returns consistent JSON error objects (localized user messages resolved client-side from `code` — zero hardcoded UI prose):

```json
{
  "error": {
    "code": "AUDIO_EDITION_MISMATCH",
    "message": "Requested audio edition does not match the selected Quran edition.",
    "details": { "edition_id": "kfgqpc-warsh-madani2-v1", "audio_edition_id": "everyayah-hafs-husary" },
    "request_id": "req_01J..."
  }
}
```

### Standard HTTP Status Codes
`200 OK` • `201 Created` • `202 Accepted` (async AI job) • `400 Bad Request` • `401 Unauthorized` • `403 Forbidden` • `404 Not Found` • `409 Conflict` • `422 Unprocessable Entity` (validator failure) • `429 Too Many Requests` (`Retry-After`) • `503 Service Unavailable`.

---

## 2. Public / Mobile Read Endpoints (No Auth Required for Guest Mode)

| Method | Path | Purpose | Key Params / Response |
| --- | --- | --- | --- |
| `GET` | `/v1/editions` | List verified Quran editions & font compatibility | Returns `edition_id`, riwayah, counting school, total verses, font URL/hash, audio count |
| `GET` | `/v1/catalog/surahs` | List available Surahs (`beta_published` + `published` only) | Query: `edition_id`, `include_beta=true`. Returns progress-agnostic metadata + review badge |
| `GET` | `/v1/editions/:editionId/surahs/:surah/manifest` | Fetch signed Offline Pack manifest (text + map + layout + optional audio) | Returns `pack_id`, `version`, `map_status`, `size_bytes`, `sha256`, signed asset URLs, **explicit `audio_status`: `available` \| `unavailable_no_fallback`** |
| `GET` | `/v1/editions/:editionId/audio` | List boundary-audited reciters matching exact `edition_id` | Never returns a mismatched riwaya reciter! |
| `POST` | `/v1/feedback` | Submit typo/alignment/UX feedback (anonymous or signed-in) | Body: `{ edition_id, map_version_id?, node_id?, category, message }` (rate-limited) |

---

## 3. Authenticated Learner Endpoints (Supabase JWT Required)

| Method | Path | Purpose | Idempotency & Security |
| --- | --- | --- | --- |
| `POST` | `/v1/sync/push` | Batch upload `sync_outbox` events (settings, sessions, attempts, mistakes) | **Strict UUID `event_id` idempotency** (`ON CONFLICT DO NOTHING`); server recomputes authoritative FSRS schedule deltas; max 200 events/batch |
| `GET` | `/v1/sync/pull` | Incremental delta pull of learner progress across devices | Query: `cursor` (updated_at + ID tie-breaker); RLS scopes strictly to `auth.uid()` |
| `GET` | `/v1/me/export` | Export all personal data as downloadable JSON (`GDPR / FR-04`) | Streams user settings, progress, attempts, schedules |
| `DELETE` | `/v1/me` | Permanently delete account & cascade-erase personal data (`GDPR / App Store`) | Requires recent re-authentication confirmation header |

---

## 4. Internal Content Studio & AI Pipeline Endpoints (RBAC Protected)

| Method | Path | Allowed Roles | Purpose |
| --- | --- | --- | --- |
| `GET` | `/v1/studio/canonical/:editionId/:surah` | `editor`, `owner`, `qualified_scholar` | Read-only view of immutable verses, hashes & alignment spans *(NO write endpoints exist!)* |
| `POST` | `/v1/studio/maps/:surah/drafts` | `editor`, `owner` | Create new editable `draft` map version (clone prior or blank) |
| `PATCH` | `/v1/studio/drafts/:mapVersionId` | `editor`, `owner` | Update nodes, clause projections, edges, citations, layout presets *(rejects if status ≠ `draft`; resets approvals on any edit!)* |
| `POST` | `/v1/studio/drafts/:mapVersionId/layout` | `editor`, `owner` | Run `elkjs` layout generation for all 3 breakpoints & persist coordinates |
| `POST` | `/v1/studio/drafts/:mapVersionId/validate` | `editor`, `owner`, `qualified_scholar` | Execute all **14 deterministic validators** (`V-01`–`V-14`); persists `validation_runs` |
| `POST` | `/v1/studio/drafts/:mapVersionId/ai/propose` | `editor`, `owner` | Enqueue async Step 2 AI Proposal (`202 Accepted` + `job_id`) |
| `POST` | `/v1/studio/drafts/:mapVersionId/ai/review` | `editor`, `owner` | Enqueue async Step 4 Independent / Step 5 Adversarial review (enforces distinct model family!) |
| `GET` | `/v1/studio/jobs/:jobId` | `editor`, `owner`, `qualified_scholar` | Poll/stream AI job status, findings JSON, cost & model audit record |
| `GET` | `/v1/studio/drafts/:mapVersionId/diff/:otherId` | `editor`, `owner`, `qualified_scholar` | Structured JSON diff of nodes, edges, clause offsets, and citations |
| `POST` | `/v1/studio/drafts/:mapVersionId/review` | `owner`, `qualified_scholar` | Record signed review decision (`approve_beta`, `request_changes`, `reject`, `approve_public`) |
| `POST` | `/v1/studio/drafts/:mapVersionId/publish` | `owner` *(beta)* / `super_admin` *(public after scholar sign-off)* | Atomic status promotion + signed CDN pack build + supersede previous version |

---

## 5. External Proxy Safety Rules (Quran Foundation API v4)

- OAuth 2.0 `client_id` & `client_secret` exist **exclusively in server environment variables**—never embedded in `apps/mobile` or `apps/admin` client bundles.
- Requests to Quran Foundation endpoints honor `429 Retry-After` with exponential backoff + jitter.
- **Hard Guardrail:** Any pipeline fetching data for AI drafting/review enforces a code-level block rejecting `source_id = 'quran-foundation-api'` (`ai_processing_ok = false`), honoring Quran Foundation's ToS ban on AI training/evaluation.
