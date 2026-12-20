# AyahAtlas — MVP Implementation Roadmap

> **Phase:** Phase 5 Deliverable (Covers Part 20 Doc #25 & Part 18)  
> **Last Updated:** `2026-12-20`  
> **Execution Rule:** Implementation starts **ONLY** after explicit founder authorization at **Task 6 (Final Pre-Development Review)**. Estimates assume a lean team or founder + AI engineering workflow (indicative pacing, not calendar guarantees).

---

## 1. Milestone Sequence (Vertical Slices, Zero Disconnected Screens)

```mermaid
flowchart LR
    M0["M0: Spike 0\n(Typography, Skia,\nAudio & Licenses)"] --> M1["M1: Monorepo,\nDB & Verified\nImport Pipeline"]
    M1 --> M2["M2: Validation,\nAI Pipeline &\nStudio v1"]
    M2 --> M3["M3: Mobile Core\n(RTL, Onboarding,\nLibrary & Editions)"]
    M3 --> M4["M4: Mind Map\nEngine (Overview,\nStudy, Linear)"]
    M4 --> M5["M5: Audio, Guided\nMemorization &\nActive Recall"]
    M5 --> M6["M6: FSRS Revision,\nOffline Packs &\nCloud Sync"]
    M6 --> M7["M7: QA Polish,\nSecurity Audit &\nClosed Beta"]
```

| Milestone | Objective | Concrete Exit Gate (Verifiable Proof) | Approx. Effort |
| --- | --- | --- | --- |
| **M0 — Technical & Legal Spikes** *(Critical Risk Reducer)* | Verify real-device KFGQPC Hafs & Warsh font shaping inside Hybrid Skia + Native `<Text>`, test `expo-audio` range-looping/background stability, archive `FONT-LICENSE.txt`, and audit EveryAyah Surah 79 (45 vs 46) & 78 (40) audio stops. | Archived screenshots on real Android + iOS showing zero clipped harakat; FPS log ≥ 55; audio loop test log; license & boundary audit report. | 1 week |
| **M1 — Foundation Monorepo, DB & Canonical Import** | Scaffold pnpm/Turborepo workspace (`packages/*`, `infrastructure/supabase`, `scripts/`). Apply 4-domain PostgreSQL schema, immutability triggers, RLS policies. Import verified **KFGQPC Hafs (46/40)** & **Warsh (45/40)** + `verse_edition_alignments`; cross-check Hafs against Tanzil. | `CT-01`, `CT-02`, `CT-03`, `CT-08` pass 100%; zero raw licensed dumps committed to public Git. | 1–1.5 weeks |
| **M2 — Content Engine, Validators, AI Pipeline & Studio v1** | Build `packages/validation` (`V-01`–`V-14`), `packages/content-engine` (`elkjs` + `PD-14` clause slicer), multi-model AI review Edge Functions, and `apps/admin` Next.js Studio v1. Generate & review Pilot #1 (**An-Nazi'at**) and Benchmark #2 (**An-Naba**) through Steps 1–6 (`beta_published`). | Both pilot Surahs pass 14/14 validators + cross-model critiques + founder beta approval + precomputed 3-breakpoint layouts. | 2–3 weeks |
| **M3 — Mobile Shell, Design System & Safe Editions** | Scaffold `apps/mobile` (Expo SDK 54/55), `packages/design-system` (light/dark tokens, IBM Plex Sans Arabic + KFGQPC fonts), i18n (`ar` RTL, `en`/`fr` keys), Onboarding (`M-01`/`M-02`), 5-tab RTL navigation, Home (`M-04`), Library/Search (`M-05`/`M-06`), Surah Detail (`M-07`), Riwaya Switcher & Licenses (`M-18`). | Full RTL visual check on compact + large phones; zero hardcoded strings; Guest mode works offline immediately. | 2 weeks |
| **M4 — Interactive Mind Map Engine (Core IP)** | Implement GPU Skia + Native `<Text>` **Overview (`M-08`)**, **Study (`M-09`)** with `shared_stem_fan` hubs (`أَلَمْ`, `لِنُخْرِجَ بِهِ`), `two_sided_comparison` (stacked/side-by-side), **Linear View (`M-10`)**, path highlighting, and Verse Sheet (`M-11`). | Smooth 55–60 FPS pan/zoom; Surah 79 (`46`/`45`) & 78 (`40`) render legibly in light & dark themes on 360 dp phone. | 2.5–3 weeks |
| **M5 — Audio, Guided Memorization & Active Recall** | Wire verified audio playback (`M-13` mini bar + full sheet, A–B range loops, repeats, speed, lock-screen, zero silent fallback), Guided Memorization Session (`M-12`), and Active Recall (`M-14`: Progressive Hide, Cloze, Next-Verse *Rabt*, dual self/objective tracking). | Complete loop works for Hafs + verified Warsh (or explicit unavailable notice if Warsh audio fails M0 audit). | 2 weeks |
| **M6 — FSRS Revision, Offline Packs & Outbox Sync** | Implement pure-TS FSRS scheduler (`packages/domain`), My Hifz (`M-15`), Revision Dashboard (`M-16`), Progress Details (`M-17`), resumable SHA-256 Offline Surah Pack downloads, optional Adult Auth (`M-03`) + Parental Gate + `sync_outbox` push/pull + Export/Delete. | Full Airplane Mode E2E test passes; idempotent sync verified; RLS cross-user isolation verified. | 2 weeks |
| **M7 — Hardening, Accessibility & Closed Beta Launch** | Complete Test Plan matrix, accessibility VoiceOver/TalkBack audit, secret & privacy SDK scan, Maestro + Playwright E2E, TestFlight + Play Internal Testing distribution with beta tester feedback loop. | All Closed Beta Release Acceptance Criteria (`test-and-qa-plan.md` §5) met. | 1.5–2 weeks |

**Total Estimated MVP Closed Beta Window:** ~**14–17 focused weeks** (3.5–4 months) for a high-craft, integrity-verified dual-riwaya pilot.

---

## 2. Post-Beta Expansion Gates (Do Not Start Early)

1. **Gate A — Scholarly Certification & Public Launch (`Phase 2`):** Engage qualified scholar(s) to audit Pilot #1 & #2 (`published` status), finalize commercial audio/font clearances, expand to **Juz Amma (37 Surahs)**, add **English & French UI**, and launch parent-managed child cloud profiles (VPC).
2. **Gate B — Ecosystem & Scale (`Phase 3`):** Expand toward 114 Surahs, evaluate Qaloon & Shu'bah editions, launch public responsive web app (`apps/web`) reusing shared packages, optional teacher/*halaqah* companion tools, and evaluate future voice/Tajweed research only under strict validation criteria.
