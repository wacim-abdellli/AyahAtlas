# AyahAtlas — Security, Privacy & Compliance Specification

> **Phase:** Phase 4 Deliverable (Covers Part 20 Doc #23 & Part 17)  
> **Last Updated:** `2026-12-20`

---

## 1. Security Posture & Threat Model Priorities

| Top Threat | Concrete Defense |
| --- | --- |
| **Unauthorized modification of Quran text** | `canonical` schema has DB immutability triggers (`trg_immutable_verses`), zero API write endpoints, SHA-256 verification on both import and mobile pack load. |
| **Publishing unreviewed AI religious content** | Hard PostgreSQL trigger blocks `published` without passed validation run + `owner` approval + `qualified_scholar` approval (`R-12`). |
| **Leaking API/LLM secrets in mobile app** | All external OAuth credentials, service-role DB keys, and LLM provider keys reside strictly in server-side Edge Function secrets. CI runs secret-scanning before every push. |
| **Cross-user progress data access** | PostgreSQL **Row-Level Security (RLS)** enabled on **every** table in `learner_progress`, enforcing `auth.uid() = user_id`. |
| **Compromised Studio admin account** | Separate RBAC role claims, short-lived sessions, MFA required for `owner`, `qualified_scholar`, and `super_admin`, full immutable audit logging. |
| **Tampered offline pack or man-in-the-middle** | TLS 1.3 transport + per-file **SHA-256 checksum validation** before atomic SQLite activation. |

---

## 2. Authentication & Row-Level Security (RLS) Matrix

- **Mobile Guest Mode:** No token, no anonymous server user created automatically → zero unnecessary server PII!
- **Mobile Adult Account:** Supabase Auth (Email + Password / Magic Link) with secure OS Keychain/Keystore token storage (`expo-secure-store`).
- **Studio Staff:** Supabase Auth + MFA (TOTP) + server-verified `role` claim.

| Table / Schema | `anon` (Guest) | `learner` | `editor` | `owner` | `qualified_scholar` |
| --- | --- | --- | --- | --- | --- |
| `canonical.*` | Read via signed CDN/public API | Read only | Read only | Read only | Read only |
| `content_maps.*` (`published`/`beta_published`) | Read only | Read only | Read only | Read + Archive | Read only |
| `content_maps.*` (`draft`) | Denied | Denied | Read/Write own | Read/Write all | Read only |
| `governance_ai.*` | Denied | Denied | Read + Create Job | Read + Beta Sign | Read + Scholar Sign |
| `learner_progress.*` | Denied | Own rows only (`auth.uid() = user_id`) | Own rows only | Own rows only | Own rows only |

*(Service-role credentials bypass RLS exclusively inside audited, input-validated server-side Edge Functions and controlled import scripts.)*

---

## 3. Privacy, Data Minimization & Children's Safety (`COPPA` / `GDPR-K`)

Because AyahAtlas serves children (`CD-01`), compliance is built into the architecture from day one:

1. **Zero Ads & Zero Tracking SDKs:** No AdMob, Meta Pixel, behavioral analytics, or device fingerprinting SDKs inside the app.
2. **Offline-First Guest Mode:** A child or parent can explore, listen, memorize, and review locally on the device with **zero account, zero email, and zero server transmission**.
3. **Neutral Age Screen & Parental Gate:** Before opening external links, feedback forms, purchases (future), or cloud account sign-up:
   - Present a **neutral age screen** without nudging children to misstate age.
   - If the user indicates a minor (under 13 US / under 16 EU-UK), keep them in local Guest mode unless a parent passes a **Parental Gate** (adult-level comprehension challenge) and sets up a **parent-managed profile** with verifiable parental consent (Phase 2 for cloud child accounts).
4. **Microphone Protection:** MVP requires **zero microphone permission**. Any future voice feature will activate the mic strictly on explicit tap with clear informed consent and disclosure.
5. **User Rights:**
   - **Data Export (`GET /v1/me/export`):** Complete machine-readable JSON copy of all personal settings, progress, attempts, and schedules.
   - **Account Deletion (`DELETE /v1/me`):** One-tap in-app deletion (required by Apple App Store & Google Play) permanently erasing server rows + revoking sessions + offering local SQLite wipe.

---

## 4. Secure AI Job Handling & Input Validation

- All API and Studio request bodies pass strict **Zod schema validation** (rejecting unknown fields, oversized strings, or malformed UUIDs).
- **Prompt-Injection Guardrail:** AI prompts consume structured, trusted `canonical` verse references and editor notes separated via strict XML/JSON delimiters; AI output is parsed strictly through Zod—never executed as code or SQL.
- **No Raw User Data Sent to LLMs:** Learner histories, emails, and progress rows are **never** sent to external AI providers.

---

## 5. Backups, Monitoring & Incident Response

- **Error Monitoring:** Privacy-scrubbed crash reporting (no emails, no IP retention, no Quran exercise history payloads) capturing only app version, OS, screen key, and stack trace.
- **Secret Rotation:** Documented quarterly rotation schedule for LLM keys, QF API credentials, and signing keys.
- **Content Correction Incident Playbook:** If any textual, alignment, or thematic error is reported:
  1. Triage severity (`Critical` = Quran text/numbering/audio mismatch; `High` = misleading thematic claim).
  2. For `Critical`: immediately withdraw affected map/audio manifest from CDN (`archived`), push silent version block so offline clients display an explicit update/notice banner—**never silently leave corrupted Quran content active**.
  3. Root-cause, patch via controlled process + full 8-step re-validation, publish new SemVer version, log public transparency note.
