# AyahAtlas — أطلس الآيات

> **Status:** `Specification Complete (Phases 0–6 Done) — Awaiting Task 6 Final Pre-Development Sign-Off`  
> **Primary Language:** Arabic (`ar`, full RTL) — architecture ready for English (`en`) and French (`fr`)  
> **Launch Strategy:** Mobile-first native iOS & Android application, followed by an internal web content & review studio, then a public web learning experience  
> **Pilot #1:** Surah An-Nazi'at (79) — Hafs Kufi (`46` verses) & Warsh Madani II (`45` verses)  
> **Visual Grammar Benchmark #2:** Surah An-Naba (78) — Hafs & Warsh (`40` verses)  
> **Last Updated:** `2026-12-20`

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
- **Planning-only boundary:** Zero application code or empty speculative folders exist yet (`CD-13`).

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
