# AyahAtlas — Functional & Non-Functional Requirements

> **Phase:** Phase 1 Deliverable (Covers Part 20 Docs #7, #8 & #9)  
> **Priority Labels:** `MVP` (Phase 1 Closed Beta), `P2` (Public Launch), `P3` (Scale).  
> **Traceability:** Every `FR-xx` maps to one of the 4 pillars (`VIS` Visual Organization, `MEM` Guided Memorization, `REC` Active Recall, `REV` Long-Term Revision) or `GOV` (Governance / Platform).

---

## 1. Functional Requirements (FR)

### 1.1 Onboarding, Localization & Preferences (`GOV`)
| ID | Requirement | Priority | Acceptance Summary |
| --- | --- | --- | --- |
| `FR-01` | Welcoming short onboarding (Welcome, visual method intro, Riwaya choice, optional goal/level/time, **Skip** & **Guest access**). | `MVP` | Completes in ≤ 4 steps with zero forced login or PII collection. |
| `FR-02` | Full Arabic RTL interface (`ar`) with zero hardcoded UI strings; i18n dictionary architecture ready for `en` & `fr`. | `MVP` | Zero layout overflow or unmirrored directional icons on iOS/Android. |
| `FR-03` | Adaptive complexity selector (`simple` / `standard` / `advanced`) altering scaffolding, chunk size, icons, and map density—never Quran text. | `MVP` | Switching complexity updates view immediately without changing canonical verses. |
| `FR-04` | Optional account creation, login, password reset, account deletion, and JSON data export (adults); neutral age screen + Parental Gate before external links/cloud accounts for children. | `MVP` (Adult auth + Gate); `P2` (Child cloud VPC) | Deleting an account removes server PII and clears cloud tokens completely. |
| `FR-05` | Theme toggle (`Light`, `Dark`, `System`) + Arabic font-size scaling ( respecting OS Dynamic Type within safe bounds). | `MVP` | Minimum WCAG AA contrast (`≥ 4.5:1` body, `≥ 3:1` large display) in both themes. |

### 1.2 Multi-Riwaya & Content Integrity (`GOV` / `VIS`)
| ID | Requirement | Priority | Acceptance Summary |
| --- | --- | --- | --- |
| `FR-06` | Independent edition selection displaying exact Qira'ah, Riwayah/Rawy, counting school, verse count, script/font, and audio availability. | `MVP` | Pilot displays Hafs Kufi (`46` in 79) vs Warsh Madani II (`45` in 79) accurately. |
| `FR-07` | Zero silent fallback: if an audio pack, font, or map version is unavailable for the selected riwaya, display an explicit Arabic explanation and block mismatched pairing. | `MVP` | Automated test confirms Warsh mode never loads Hafs text or audio. |
| `FR-08` | Visible provenance & review status badge per Surah map (*Beta: Source-Grounded & Editorially Reviewed* vs *Scholar-Certified*), plus tap-to-view tafsir citations & licenses/attribution screen. | `MVP` | Tapping attribution displays KFGQPC/Tanzil/source credits and active map version. |
| `FR-09` | Immutable canonical Quran text enforced at database, API, and Studio UI layers. | `MVP` | Standard admins & AI agents cannot mutate `canonical_verses` rows. |

### 1.3 Surah Library, Search & Mind Map Engine (`VIS`)
| ID | Requirement | Priority | Acceptance Summary |
| --- | --- | --- | --- |
| `FR-10` | Surah library listing published/beta Surahs with status, progress summary, riwaya badge, and offline download state. | `MVP` | Clear distinction between available Surahs and upcoming Surahs (*coming soon*, non-broken). |
| `FR-11` | Instant offline search across Surah names, Arabic themes, and normalized Arabic verse text (within active edition only). | `MVP` | Search handles stripped vs diacritized Arabic queries cleanly inside active edition. |
| `FR-12` | **Mind Map Overview Mode:** full Surah macro structure showing Main Themes, Thematic Sections, and typed semantic connections (Sequential, Contrast, Q&A, Cause-Consequence, etc.) with pan/zoom and expand/collapse. | `MVP` | Smooth pan/zoom with legible labels on 360 dp wide phones; tapping a section opens Study Mode. |
| `FR-13` | **Mind Map Study Mode:** focused single-section view displaying crisp KFGQPC verse text, adjacent semantic relationships, optional non-destructive shared-stem hubs (`أَلَمْ`, `لِنُخْرِجَ بِهِ`), memorization hints, and quick actions. | `MVP` | Clause projections deterministically reassemble exact canonical verse strings (`PD-14`). |
| `FR-14` | Seamless toggle between **Map View** and **Linear Reading View** (clean Mushaf-inspired sequential verse list preserving section dividers and colors). | `MVP` | Scroll/selected verse state preserved across mode switches. |
| `FR-15` | Path highlighting: tap a node or relationship to highlight the logical sequence from theme → section → verse → transition. | `MVP` | Highlighting dims unrelated nodes calmly without harsh flashing. |

### 1.4 Guided Memorization & Audio (`MEM`)
| ID | Requirement | Priority | Acceptance Summary |
| --- | --- | --- | --- |
| `FR-16` | **Learn Mode:** guided section flow (Understand Theme → Listen → Read & Follow → Notice *Rabt* Transition → Ready for Recall). | `MVP` | Learners can jump freely between steps; no locked punitive gates. |
| `FR-17` | **Listen & Repeat Mode:** edition-matched verse playback, section playback, custom ayah-range loop (`A → B`), repeat counter (1, 3, 5, 10, ∞), playback speed (`0.75×`–`1.5×`), background audio + lock-screen controls, and resume position. | `MVP` | Active verse highlights in sync via verified millisecond timestamps or per-ayah tracks. |
| `FR-18` | Downloadable **Offline Surah Pack** (edition text + font metadata + published map + optional audio) with size preview, progress bar, cancel, and delete controls. | `MVP` | Full learning loop works in Airplane Mode after download. |

### 1.5 Active Recall (`REC`)
| ID | Requirement | Priority | Acceptance Summary |
| --- | --- | --- | --- |
| `FR-19` | **Progressive Text Hiding:** instant toggle to show full text, first-word hint per verse, keyword anchors, or completely hidden Arabic text (tap-to-peek per verse or card). | `MVP` | Peek events count calmly in session summary without shaming. |
| `FR-20` | **Missing-Word (Cloze) Recall:** blank selected words inside a verse or group and let learners reveal/check or pick from edition-accurate options. | `MVP` | Zero cross-riwaya distractor words; exact canonical punctuation/orthography preserved. |
| `FR-21` | **Next-Verse & Transition (*Rabt*) Recall:** prompt the learner with the end of a verse or section and ask which verse/section follows (ordering cards or reveal-check). | `MVP` | Links errors directly back to the semantic edge on the mind map. |
| `FR-22` | Dual Mastery Tracking: record **self-assessed confidence** (*Again / Hard / Good / Easy*) **separately** from **objective exercise results** (accuracy, peeks, attempts). | `MVP` | UI never claims "100% mastered" from a single completed exercise. |
| `FR-23` | Optional *Quiz* mode and gentle untimed/timed recall challenges. | `P2` | Deferred per `CD-11`. |

### 1.6 Revision & Personal Progress (`REV`)
| ID | Requirement | Priority | Acceptance Summary |
| --- | --- | --- | --- |
| `FR-24` | **FSRS Revision Scheduler** computing next review dates for thematic sections and *Rabt* transitions using recall ratings, objective accuracy, elapsed time, and configured daily time budget. | `MVP` | Deterministic pure-TypeScript FSRS engine covered by unit tests. |
| `FR-25` | **Revision Dashboard:** Today's calm plan, Upcoming 7-day forecast, Weak Sections & Transitions, and Historical Progress log. | `MVP` | Respects learner's daily time cap; overdue items reschedule gently with zero guilt copy. |
| `FR-26` | **Progress Dashboard:** Tracks exact 6-state status per section (*Not started, Currently learning, Memorized [self-assessed], Needs revision, Recently revised, Strongly retained [repeated objective performance]*). | `MVP` | Clearly labels self-assessed vs repeatedly tested states. |
| `FR-27` | Local-first **Outbox Sync:** writes all progress/attempts to `expo-sqlite` immediately and syncs idempotently to Supabase when online (authenticated users only). | `MVP` | Airplane-mode edits survive app restart and converge cleanly on reconnect. |
| `FR-28` | Opt-in local calm reminder notifications (time-of-day only, zero push marketing). | `P2` | Configurable or completely off; uses OS local notifications. |

### 1.7 Internal Content Studio & AI Governance (`GOV`)
| ID | Requirement | Priority | Acceptance Summary |
| --- | --- | --- | --- |
| `FR-29` | Secure desktop Next.js Studio with role-based access (`editor`, `owner`, `qualified_scholar`, `super_admin`). | `MVP` (v1 internal) | Unauthenticated or non-privileged requests rejected by server + RLS. |
| `FR-30` | Draft creation, read-only canonical verse importer, thematic section/node/clause-projection editor, semantic edge creator, and `elkjs` layout generator with mobile viewport preview simulator. | `MVP` (v1 internal) | Cannot save a draft with altered canonical text or broken clause offsets. |
| `FR-31` | AI orchestration pipeline: Source Prep → Proposal → Deterministic Validators → Independent Cross-Model Review → Adversarial Second Review → Audit Log persistence. | `MVP` (v1 internal) | Every run records model ID, prompt version, source versions, severity, and pass/fail. |
| `FR-32` | Explicit status state machine (`draft`, `ai_analysis_pending`, `ai_review_failed`, `awaiting_owner_review`, `beta_published` *(temporary labeled beta)*, `awaiting_qualified_review`, `approved`, `published`, `archived`, `superseded`) + version diff + rollback. | `MVP` (v1 internal) | DB constraint forbids `published` without qualified scholarly approval record (`R-12`). |

---

## 2. Non-Functional Requirements (NFR)

| ID | Category | Requirement & Target | Verification Method |
| --- | --- | --- | --- |
| `NFR-01` | **Performance (Map)** | Mind map pan/zoom ≥ **55–60 FPS** on mid-range Android (API 28, 3 GB RAM) and iOS 15.1+; initial Overview load < **300 ms** offline from SQLite. | Spike 0 + device profiling |
| `NFR-02` | **Performance (App)** | Cold start to Home screen < **2.5 s** on target mid-range hardware; offline audio play trigger < **400 ms**. | Real-device timing tests |
| `NFR-03` | **Offline & Resilience** | 100% of downloaded Surahs (text, map, recall, FSRS review, downloaded audio) work with zero network; graceful recovery on partial download interruption. | Airplane-mode E2E test |
| `NFR-04` | **Typography & RTL** | Zero clipped, detached, or overlapping Uthmani diacritics across Hafs & Warsh KFGQPC fonts on all target OS versions; 100% RTL mirror compliance. | Visual device matrix + screenshot diff |
| `NFR-05` | **Accessibility** | Dynamic font scaling (up to 1.3× UI / 1.5× Quran text), VoiceOver/TalkBack Arabic labels, WCAG AA contrast (`4.5:1` / `3:1`), ≥ 44–52 dp touch targets, Reduce Motion honored. | Manual screen-reader + contrast audit |
| `NFR-06` | **Data Integrity** | SHA-256 checksum validation on every imported text bundle & downloaded offline pack; atomic SQLite transactions prevent half-written state. | Automated integrity test suite |
| `NFR-07` | **Security & Privacy** | TLS 1.3 in transit, RLS on every user/draft table, zero private secrets in mobile binary, zero third-party ad/tracking SDKs, server-side input validation (Zod). | Static scan + RLS policy tests |
| `NFR-08` | **Compliance** | COPPA, GDPR-K, Google Play Families Policy, Apple Kids Category readiness; clear KFGQPC/Tanzil/source attribution; zero QF raw dumps in Git or AI training. | Pre-release compliance checklist |
| `NFR-09` | **Maintainability** | Strict TypeScript across monorepo; zero hardcoded UI copy; shared domain/validation packages used identically by Mobile, Admin Studio, and Edge Functions. | CI typecheck + lint + unit tests |
| `NFR-10` | **Storage Budget** | Single Surah offline pack (text + map + shared font subset) ≤ **1 MB** excluding audio; ≤ **15 MB** including standard 64 kbps audio for a ~45-verse Surah. | Pack size measurement |
| `NFR-11` | **Observability** | Privacy-aware crash/error reporting (no PII, no verse-history exfiltration) + full immutable server audit trail for content edits and AI runs. | Studio audit-log test |
