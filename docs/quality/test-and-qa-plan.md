# AyahAtlas — Testing, Verification & QA Plan

> **Phase:** Phase 5 Deliverable (Covers Part 20 Doc #24 & Part 19)  
> **Last Updated:** `2026-12-20`  
> **Release Rule:** A milestone is **never** complete merely because a screen renders. Every milestone must pass its applicable Content, Functional, Visual, and Engineering acceptance gates below.

---

## 1. Content Integrity Tests *(Zero-Tolerance Blocker Suite)*

| Test ID | Verification | Pass Criterion |
| --- | --- | --- |
| `CT-01` | **Authoritative Text Diff** | Imported KFGQPC Hafs matches Tanzil Uthmani oracle (documented orthographic normalization rules only; zero letter/word/harakah discrepancy). Warsh verified against official KFGQPC print checksum. |
| `CT-02` | **Edition Identity Guard** | Every row in `canonical_verses` binds to exact `edition_id`; Surah 79 = **46** in Hafs Kufi & **45** in Warsh Madani II; Surah 78 = **40** in both. |
| `CT-03` | **Alignment Span Continuity** | `verse_edition_alignments` covers 100% of Surah verses in both directions with zero gaps, inversions, or lost verses (`1:1`, `1:N`, `N:1`). |
| `CT-04` | **All 14 Deterministic Validators (`V-01`–`V-14`)** | 100% pass rate on every candidate map version—including `V-07` exact Unicode reassembly of `shared_stem_fan` clause projections (`أَلَمْ`, `لِنُخْرِجَ بِهِ`). |
| `CT-05` | **Audio Boundary & Riwaya Lock** | Every linked audio pack passes listening + boundary-count check (An-Nazi'at Kufi 46 vs Madani II 45; An-Naba 40); API/UI rejects any mismatched riwaya pairing (`AUDIO_EDITION_MISMATCH`). |
| `CT-06` | **Zero Silent Fallback Test** | Switching to Warsh when Warsh audio is absent shows explicit Arabic explanation and keeps audio idle—never plays Hafs audio. |
| `CT-07` | **Attribution & License Audit** | Every displayed source, font, and audio edition links to its verified license record inside Settings → Sources & Licenses. |
| `CT-08` | **DB Immutability & Publication Gate** | Automated SQL tests verify `UPDATE`/`DELETE` on `canonical_verses` throws exception; `status = 'published'` without `qualified_scholar` sign-off throws exception (`R-12`). |

---

## 2. Functional Test Matrix

- **Onboarding & Preferences:** 4-step flow, Skip works, Guest mode requires zero login, Riwaya switcher updates verse counts & fonts immediately, Complexity (`simple`/`standard`/`advanced`) adapts scaffolding without altering Quran text.
- **Mind Map Interaction:** Overview expand/collapse, pan/zoom/reset, path highlight, Study view focus, Linear view toggle preserving active verse, `shared_stem_fan` tap plays full canonical verse.
- **Audio Player:** Verse play, section play, A–B range loop (`×1/×3/×5/×10/∞`), speed (`0.75×–1.5×`), background/lock-screen controls, interruption handling (phone call / headphones unplug), offline playback.
- **Memorization & Active Recall:** 4-state hide cycle, tap-to-peek counter, cloze blank validation (edition-accurate), next-verse *Rabt* prompt, separate objective accuracy vs self-assessed rating storage.
- **FSRS Revision:** Pure-TS unit tests verifying interval progression, overdue handling, *Again/Hard/Good/Easy* transitions, daily cap behavior, zero guilt copy.
- **Offline & Sync:** Download pack → enable Airplane Mode → kill & relaunch app → complete 3 recalls → reconnect → verify idempotent push (`event_id` deduped on retry) and cross-device delta pull.
- **Account & Child Safety:** Parental Gate blocks external links/auth; JSON export complete; in-app account deletion wipes server PII.

---

## 3. Visual, Arabic RTL & Device Test Matrix

| Device Tier | Viewport / OS | Required Checks |
| --- | --- | --- |
| **Compact Android** *(Baseline Floor)* | `360 × 640 dp`, Android 9–11, 3 GB RAM | KFGQPC Hafs & Warsh diacritics zero clipping, no horizontal overflow, `two_sided_comparison` stacks cleanly, pan/zoom ≥ 55 FPS. |
| **Modern Android** | `412 × 915 dp`, Android 14/15 | RTL tab order, notch/edge-to-edge safe areas, lock-screen media notification. |
| **Compact iOS** | iPhone SE / mini (`375 × 667 pt`), iOS 15.1+ | CoreText Arabic shaping, Dynamic Type scaling, keyboard avoidance, dark mode contrast. |
| **Large iOS** | iPhone Pro Max (`430 × 932 pt`), latest iOS | Generous spacing, mini audio bar clearance above home indicator. |
| **Tablet (iPad / Android Tab)** | `768+ dp` / landscape | Side-by-side `two_sided_comparison`, max `680 dp` linear reading width. |
| **Desktop Browser (Studio)** | `1280 × 720+` (Chrome, Edge, Safari) | 3-pane Studio editor, Mobile Frame Preview Simulator, diff viewer. |

**Visual Checklist (Every Screen):** Light & Dark themes (WCAG AA `4.5:1` / `3:1`), RTL icon mirroring, `Loading` / `Empty` / `Offline` / `Error` states, VoiceOver/TalkBack Arabic labels, Reduce Motion check.

---

## 4. Engineering Test Pyramid

- **Unit Tests (`Vitest` / `Jest`):** `packages/domain` (FSRS, edition resolver, alignment mapper, recall scorer), `packages/validation` (all 14 validators + Zod schemas), `packages/content-engine` (clause projection slicer & reassembler). Target ≥ **90% coverage** on domain & validation packages.
- **Integration Tests:** Controlled import script, Supabase PostgreSQL migrations + **RLS policy matrix tests** (verify `anon` and cross-user isolation + immutability triggers), SQLite Outbox retry/conflict tests.
- **API & Security Tests:** Invalid payloads, missing JWT, wrong RBAC role, Quran Foundation AI-exclusion check, secret-scan CI check (`gitleaks`).
- **E2E Tests (`Maestro` for Mobile, `Playwright` for Studio):** Critical happy paths (Guest Onboarding → Overview → Study → Recall → FSRS; Studio Draft → Validate → Diff → Gate Check).
- **Performance Tests:** Cold start `< 2.5 s`, offline Overview load `< 300 ms`, pan/zoom FPS trace, single-Surah pack size ≤ `15 MB` (64 kbps audio).

---

## 5. Closed Beta Release Acceptance Criteria

1. Zero `Critical` or `High` open defects across Content, Security, or Crash categories.
2. Pilot #1 (**Surah An-Nazi'at**, Hafs 46 + Warsh 45) & Benchmark #2 (**Surah An-Naba**, 40) verified through Steps 1–6 with explicit *Beta* status badge.
3. 100% pass on `CT-01` through `CT-08`.
4. Real-device Spike 0 benchmarks archived for iOS + mid-range Android.
5. Privacy Policy, Sources & Licenses attribution page, and in-app Account Export/Delete verified live.
