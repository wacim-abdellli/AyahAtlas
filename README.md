# AyahAtlas — أطلس الآيات

> **Status:** `Core Monorepo Implemented & Verified (M0–M7 Code Foundation Complete)`  
> **Primary Language:** Arabic (`ar`, full RTL) — architecture ready for English (`en`) and French (`fr`)  
> **Launch Strategy:** Mobile-first native iOS & Android application, followed by an internal web content & review studio, then a public web learning experience  
> **Pilot #1:** Surah An-Nazi'at (79) — Hafs Kufi (`46` verses) & Warsh Madani II (`45` verses)  
> **Visual Grammar Benchmark #2:** Surah An-Naba (78) — Hafs & Warsh (`40` verses)  
> **Last Updated:** `2026-12-20`

## Implemented Monorepo & Verification Commands

```bash
node scripts/import-quran.mjs      # Download & verify KFGQPC Hafs (6,236) & Warsh (6,214) into gitignored /data/
node scripts/sync-flutter-assets.mjs # Copy verified offline JSON & unaltered KFGQPC fonts into gitignored Flutter assets/
node scripts/build-pilot-maps.mjs  # Generate ELK layouts & validate Surah 79 & 78 (14/14 deterministic checks)
cd apps/mobile_flutter
flutter pub get
flutter analyze                    # Static analysis (0 issues)
flutter test                       # Run SHA-256, font, 40/40, 46/46, 45/45, FSRS & audio-guard tests
flutter run -d <device_id>         # Live hot-reload debug on real Android/iOS phone!
```

### Shared Backend, Validators & Internal Studio (Phase 2)
```bash
pnpm install             # Install shared TS packages + Next.js Studio
pnpm build               # Build 5 shared packages
pnpm test                # Run domain + 14-validator unit tests
pnpm admin:dev           # Run Next.js Content Studio on http://localhost:3001
```

### Live Audit Findings (`docs/quality/spike-0-source-and-audio-audit.md`)
- Confirmed **Surah 79 divergence** empirically against KFGQPC bytes: **`Hafs 37–38` ↔ `Warsh 37` (`N:1`)**.
- Caught **EveryAyah Warsh audio boundary mismatch**: `warsh_yassin_al_jazaery_64kbps` & `warsh_ibrahim_aldosary_128kbps` contain **46 Kufi files**, whereas `warsh_Abdul_Basit_128kbps` contains **45 Madani II files** (`boundary_audit_ok` stays `false` until ear-verified).

### Remaining External / Hardware Steps
- Connect a live **Supabase** project & apply `infrastructure/supabase/migrations/0001..0005.sql`.
- Run **Expo Dev Build** on real iOS (15.1+) and Android (API 28+) hardware for KFGQPC font diacritic screenshots & `expo-audio` looping benchmarks.
- Provision distinct LLM API keys for Step 2 / 4 / 5 server-side AI pipeline jobs.
- Complete qualified scholarly review prior to promoting `beta_published` → `published`.

---

## What Is AyahAtlas?

**AyahAtlas (أطلس الآيات)** is a Quran memorization and visual learning platform built around **intelligent, source-grounded, human-reviewed interactive mind maps**.

Rather than presenting a Surah as an isolated, flat list of verses, AyahAtlas reveals its authentic thematic architecture and wires that visual map directly into **Visual Organization**, **Guided Memorization**, **Active Recall**, and **Long-Term FSRS Revision**.

---

## Non-Negotiable Principles

- **Quranic integrity before convenience:** Immutable, read-only canonical text from verified licensed sources with SHA-256 checksums—never LLM-generated.
- **Multi-riwaya by design:** Distinct Qira'at, Riwayat, scripts/fonts, counting schools (*‘Ad al-Ay*), alignment spans, and audited audio editions. Zero silent fallback.
- **AI-assisted, never AI-published:** 14 deterministic code validators + cross-model adversarial review + founder review (Beta) + mandatory qualified scholarly gate (Public).
- **Arabic-first RTL, multilingual-ready:** Zero hardcoded strings, logical layout properties, EN/FR-ready i18n.
- **Calm, child-safe & offline-first:** Zero ads, zero tracking SDKs, Guest-first local storage, Parental Gate.
- **Compliance hygiene:** Raw licensed Quran datasets, fonts, and audio remain strictly gitignored (`data/`).

---

## Complete Documentation Index

### Root Governance
- [PROJECT_DECISIONS.md](PROJECT_DECISIONS.md) — Confirmed decisions (`CD-01`–`13`), delegated defaults (`PD-03`–`15`), assumptions, rejected alternatives.
- [OPEN_QUESTIONS.md](OPEN_QUESTIONS.md) — Resolved Round 1 decisions + optional Rounds 2–3 overrides.
- [RISKS.md](RISKS.md) — 12-item risk register (`R-01`–`12`).
- [AGENT_RULES.md](AGENT_RULES.md) — Enforceable rules for AI agents & engineers.

### Discovery & Product
- [docs/discovery/product-vision.md](docs/discovery/product-vision.md) — Executive vision, pillars & pilot rationale.
- [docs/discovery/initial-research.md](docs/discovery/initial-research.md) — Verified sources, licensing, *‘Ad al-Ay*, tafsir APIs & visual audit of Surah An-Naba reference.
- [docs/product/product-strategy-and-brief.md](docs/product/product-strategy-and-brief.md) — Product brief, phased strategy & KPIs.
- [docs/research/competitor-analysis.md](docs/research/competitor-analysis.md) — Competitor matrix & differentiation thesis.
- [docs/product/personas-and-journeys.md](docs/product/personas-and-journeys.md) — 5 personas, adaptive matrix & 4 end-to-end journeys.
- [docs/product/mvp-roadmap.md](docs/product/mvp-roadmap.md) — Milestones `M0`–`M7`, exit gates & post-beta expansion gates.

### Requirements & UML
- [docs/requirements/functional-and-nonfunctional.md](docs/requirements/functional-and-nonfunctional.md) — `FR-01`–`32` & `NFR-01`–`11`.
- [docs/requirements/ia-and-use-cases.md](docs/requirements/ia-and-use-cases.md) — 5-tab RTL IA, Studio IA, Use-Case / Activity / Sequence / State UML diagrams.

### Mind Map Engine, Multi-Riwaya & AI Governance (Core IP)
- [docs/content-governance/mind-map-specification.md](docs/content-governance/mind-map-specification.md) — Hierarchy, 9 semantic edges, layouts, Overview/Study/Linear, JSON schema.
- [docs/content-governance/quran-content-and-riwayat.md](docs/content-governance/quran-content-and-riwayat.md) — Edition tuple, cross-edition alignments, import pipeline, audio audit, rights matrix.
- [docs/content-governance/ai-pipeline-and-review.md](docs/content-governance/ai-pipeline-and-review.md) — 8-step workflow, 14 deterministic validators (`V-01`–`14`), cross-model rubric.
- [docs/content-governance/pilot-surah-blueprint.md](docs/content-governance/pilot-surah-blueprint.md) — Draft structural blueprints for An-Nazi'at (79) & An-Naba (78).

### UX/UI & Design System
- [docs/ux-ui/ux-specification.md](docs/ux-ui/ux-specification.md) — Experience principles, 19 mobile screens + Studio screens, accessibility.
- [docs/ux-ui/design-system.md](docs/ux-ui/design-system.md) — Brand, Light/Dark WCAG palettes, KFGQPC + IBM Plex Arabic typography, component specs.
- [docs/ux-ui/wireframes-and-flows.md](docs/ux-ui/wireframes-and-flows.md) — RTL mobile wireframes & desktop Content Studio layout.

### Architecture, Database, API, Security & Operations
- [docs/architecture/technical-architecture.md](docs/architecture/technical-architecture.md) — System diagram, target monorepo, `ADR-001`–`008`.
- [docs/database/database-specification.md](docs/database/database-specification.md) — 4-domain ER diagram, PostgreSQL DDL, SQLite mirror, indexes & backups.
- [docs/api/api-specification.md](docs/api/api-specification.md) — Public/mobile, authenticated sync, and Studio/AI API contracts.
- [docs/architecture/security-and-privacy.md](docs/architecture/security-and-privacy.md) — Threat model, RLS matrix, COPPA/GDPR-K, incident playbook.
- [docs/architecture/deployment-and-maintenance.md](docs/architecture/deployment-and-maintenance.md) — Environments, CI/CD, decoupled content packs, maintenance cadence.

### Quality, Formal French Specification & Implementation Handoff
- [docs/quality/test-and-qa-plan.md](docs/quality/test-and-qa-plan.md) — `CT-01`–`08`, functional, visual/device matrix, engineering pyramid & Beta criteria.
- [docs/cahier-des-charges/CAHIER_DES_CHARGES_AYAHATLAS.md](docs/cahier-des-charges/CAHIER_DES_CHARGES_AYAHATLAS.md) — **Formal French Cahier des Charges (v1.0)**.
- [docs/architecture/coding-agent-implementation-guide.md](docs/architecture/coding-agent-implementation-guide.md) — Invariants, package boundaries, 10-step loop & Spike 0 checklist.
