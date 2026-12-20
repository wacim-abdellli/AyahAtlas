# AyahAtlas — Coding Agent Implementation Guide

> **Phase:** Phase 6 Deliverable (Covers Part 20 Doc #28)  
> **Last Updated:** `2026-12-20`  
> **Status:** `LOCKED — Do NOT begin coding until the founder explicitly authorizes M0.`

---

## 1. Pre-Flight Checklist (Read Before Writing Any Code)

Every future coding agent assigned a milestone **must**:
1. Read [AGENT_RULES.md](../../AGENT_RULES.md) and [PROJECT_DECISIONS.md](../../PROJECT_DECISIONS.md).
2. Read the exact specification docs referenced for that milestone in [mvp-roadmap.md](../product/mvp-roadmap.md).
3. Confirm the founder explicitly authorized starting the milestone (`CD-13`).
4. Verify no unresolved `Critical` risk blocker applies to the milestone in [RISKS.md](../../RISKS.md).

---

## 2. Hard Engineering Invariants (Never Break These)

1. **Zero LLM-generated Quran text:** Only import canonical verses from official verified files via `scripts/import-quran`.
2. **Immutable `canonical` domain:** Never expose `UPDATE`/`DELETE` endpoints or Studio controls touching `canonical.canonical_verses`.
3. **Edition-scoped keys everywhere:** Every verse lookup, audio track, search query, map binding, and progress row carries `edition_id` (`kfgqpc-hafs-kufi-v1`, `kfgqpc-warsh-madani2-v1`). Never assume global `surah:ayah`.
4. **Zero silent fallback:** If requested riwaya audio or map is missing, return `unavailable_no_fallback` and render an explicit Arabic explanation.
5. **Non-destructive clause projections (`PD-14`):** `shared_stem_fan` hubs (`أَلَمْ`, `لِنُخْرِجَ بِهِ`) slice canonical verses by `(start_codepoint, end_codepoint)` and must pass validator `V-07` exact reassembly.
6. **Zero hardcoded UI strings:** All UI text flows through i18n keys (`ar` primary RTL; `en`/`fr` placeholders ready).
7. **RTL-safe layout only:** Use `marginStart`/`marginEnd`, `paddingStart`/`paddingEnd`, `start`/`end`, and mirror directional icons automatically.
8. **Zero secrets in client bundles:** QF OAuth secrets, Supabase service role, and LLM API keys stay strictly inside server Edge Functions/env.
9. **No Quran Foundation data in Git or AI prompts:** Enforce `ai_processing_ok = false` in code inside the AI pipeline runner.
10. **No mock auth / fake backends in production milestones:** Real RLS, real SQLite persistence, real validation errors.

---

## 3. Milestone Execution Loop (Mandatory 10-Step Protocol)

For each milestone `M0`–`M7`:
1. Re-read milestone specs.
2. State concise objective in your update.
3. Verify dependencies & environment prerequisites.
4. Present/record a brief technical plan.
5. Implement one coherent vertical slice (shared types → domain/validation → API/DB → UI).
6. Run unit, integration, typecheck, lint, i18n, and content-integrity tests.
7. Visually inspect rendered UI/screenshots across `360 dp` phone, large phone, tablet, Light & Dark themes, and Arabic RTL diacritics.
8. Fix every discovered defect before proceeding.
9. Update living docs (`PROJECT_DECISIONS.md`, `RISKS.md`, changelogs).
10. Report completion with concrete verification evidence and honest remaining limitations.

---

## 4. Exact Package Boundaries When Scaffolding M1

| Package | Allowed Imports | Responsibilities |
| --- | --- | --- |
| `packages/shared-types` | None (pure TS types) | DTOs, edition tuples, status enums, mind-map JSON types, i18n key types |
| `packages/design-system` | None (tokens/theme JSON/TS) | Colors (Light/Dark), typography scale, spacing, radii, semantic edge styles |
| `packages/validation` | `shared-types`, `zod` | All 14 deterministic validators (`V-01`–`V-14`), Zod request/response schemas |
| `packages/domain` | `shared-types` | Pure TS: Edition Resolver, Alignment Span Mapper, FSRS scheduler, Recall evaluators, Sync reducer |
| `packages/content-engine` | `shared-types`, `validation`, `elkjs` | Clause slicer/reassembler, `elkjs` 3-breakpoint precomputed layout generator |
| `apps/mobile` | `shared-types`, `domain`, `validation`, `design-system` | Expo app (**must NOT import `elkjs` or server SDKs!**) |
| `apps/admin` | All `packages/*` | Next.js desktop Studio calling Supabase Edge Functions |

---

## 5. Spike 0 Exit Checklist (First Code Ever Written — Upon Approval)

Before committing to `M1` full architecture:
- [ ] Bundle unaltered KFGQPC Hafs & Warsh fonts in a minimal Expo Dev Build.
- [ ] Render **Surah 79** sample lines inside **Hybrid Skia Canvas + Native `<Text>`** on **1 real mid/low-tier Android (API 28–31)** + **1 real iOS device**; capture screenshots in Light & Dark mode proving zero clipped harakat and ≥ 55 FPS pan/zoom.
- [ ] Test **`expo-audio`** verse-range looping (`A→B ×3`), `0.75×/1.0×/1.25×` speed, seeking latency, and background/lock-screen playback on real Android & iOS.
- [ ] Record pass/fail result in a new ADR update (or trigger RNTP v5 fallback evaluation if `expo-audio` fails).
- [ ] Archive KFGQPC `FONT-LICENSE.txt` and audit EveryAyah Surah 79/78 Warsh audio boundaries.
