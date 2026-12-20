# AyahAtlas — Deployment, CI/CD & Maintenance Plan

> **Phase:** Phase 5 Deliverable (Covers Part 20 Doc #26)  
> **Last Updated:** `2026-12-20`

---

## 1. Environments

| Environment | Purpose | Backend / Database | Mobile Channel |
| --- | --- | --- | --- |
| **Local (`dev`)** | Developer & agent iteration | Local Supabase CLI (Docker) + SQLite | Expo Dev Client / Simulator |
| **Staging (`staging`)** | Integration, RLS, AI pipeline & QA device matrix | Dedicated Supabase Staging project | EAS Preview (Internal APK / Ad-Hoc) |
| **Closed Beta (`beta`)** | Founder + invited testers (Pilot #1 & #2) | Production Supabase (`beta_published` visible) | TestFlight + Google Play Internal Testing |
| **Production (`prod`)** | Public launch after scholarly certification (`CD-12`) | Production Supabase (PITR backups enabled) | Apple App Store + Google Play Production |

---

## 2. Build & Release Pipeline (CI/CD — GitHub Actions + EAS)

1. **Every Pull Request:**
   - TypeScript strict typecheck (`pnpm typecheck`)
   - Lint & formatting + **no-hardcoded-UI-string i18n check**
   - Unit tests (`packages/domain`, `packages/validation`, `packages/content-engine`)
   - Secret scan (`gitleaks`) + block check preventing raw Quran API dumps from entering Git (`R-03`)
   - PostgreSQL migration dry-run + RLS policy test suite
2. **Content Pack Publishing Pipeline (Decoupled From App Binary Releases!):**
   - Publishing a new Surah or updating an approved mind map builds an immutable versioned CDN bundle (JSON + layout coords + SHA-256 manifest).
   - Mobile apps discover new content via `/v1/catalog/surahs` — **zero app-store resubmission required** to ship new verified Surahs!
3. **Mobile Releases (`EAS Build` & `EAS Submit`):**
   - Native binary builds strictly for native dependency or SDK upgrades.
   - Carefully scoped OTA updates (`eas update`) only for safe JS/UI fixes—never changing canonical text handling silently.

---

## 3. Hosting & Infrastructure Stack (Lean Budget Profile)

- **Database, Auth & Edge Functions:** Supabase (Free tier during M0–M2; Pro tier for PITR backups and SLA starting at Closed Beta/Public).
- **Content Studio (`apps/admin`):** Vercel (private deployment protected by Supabase Auth + MFA + optional IP allowlist).
- **Signed Offline Packs & Licensed Audio CDN:** Cloudflare R2 (zero egress fees, signed URLs / immutable cache headers) or Supabase Storage CDN for beta volume.
- **LLM Review Jobs:** Executed asynchronously inside server-side Edge Functions/workers only when an editor triggers a run (zero per-learner runtime LLM cost!).

---

## 4. Ongoing Maintenance & Content Governance Cadence

| Activity | Frequency | Owner |
| --- | --- | --- |
| **Dependency & Expo Security Patches** | Monthly | Engineering |
| **Automated DB Backups / PITR Check** | Daily (automated) + Quarterly restore drill | Engineering / Ops |
| **Canonical Checksum Integrity Sweep** | After every import or DB restore | Automated Script |
| **External Source License Re-Verification** | Semi-annual + before any monetization change | Founder / Legal |
| **User Feedback & Error-Report Triage** | Weekly (`Critical` Quran errors within 24 h!) | Founder + Scholar |
| **AI Prompt & Model Benchmark Review** | Whenever switching LLM providers/versions | Engineering + Founder |
| **Secret & API Key Rotation** | Quarterly | Engineering |
