# AyahAtlas — Project Decisions Register

> **Last Updated:** `2026-12-20`  
> **Governance Rule:** Proposed decisions (`PD`) become Confirmed Decisions (`CD`) upon founder approval. During Discovery Phase 0 (`2026-12-20`), the founder approved Round 1 recommendations (`Option A` × 3), the 7-phase specification plan, and requested best-practice Principal defaults for the remaining planning items (clearly marked as `Founder-Delegated Default` where not individually itemized).

---

## 1. Confirmed Decisions (Founder-Approved)

| ID | Decision | Rationale / Scope | Date |
| --- | --- | --- | --- |
| `CD-01` | **Inclusive target audience with adaptive complexity** | Serve children, beginners, adults, people who struggle with memorization, regular learners, and advanced Hifz students. Adapt visual complexity and learning scaffolding—never alter canonical Quran text. | 2026-12-20 |
| `CD-02` | **Arabic primary UI (`ar`, full RTL), EN/FR-ready** | Deliver full RTL support, accurate Arabic typography/shaping, proper Quranic diacritics, zero hardcoded UI strings, and i18n architecture ready for English (`en`) and French (`fr`). | 2026-12-20 |
| `CD-03` | **AI-assisted, human-reviewed & scholarly-gated mind maps** | AI proposes, critiques, and improves content structures; AI review runs on every generation and modification; the founder personally inspects and approves content; qualified Quran-content review is required for substantive scholarly interpretations, thematic explanations, and religious claims. No unapproved map may become public. | 2026-12-20 |
| `CD-04` | **Mobile-first platform sequence with shared core** | Sequence: (1) Native Android & iOS learning app, (2) Internal web admin & mind map review studio, (3) Public responsive website & web learning app after mobile validation. Share backend services, domain logic, models, and validation rather than building disconnected apps. | 2026-12-20 |
| `CD-05` | **Multi-riwaya foundational architecture from day one** | Never design solely around Hafs. Support distinct Qira'at, Riwayat/Rawis, text editions, scripts/typography, verse-numbering systems, reciters/audio editions, and validation records. Never claim unsupported riwayat; never silently substitute one riwaya's text or audio for another. | 2026-12-20 |
| `CD-06` | **Immutable, source-verified canonical Quran text** | Quran text is strictly read-only and imported through a controlled, verified process preserving source, edition ID, version, import date, license, verification method, and checksum. Never generate Quran text using an LLM. | 2026-12-20 |
| `CD-07` | **Four interconnected learning experiences** | Product value centers on: (1) Visual Organization, (2) Guided Memorization, (3) Active Recall, (4) Long-Term Revision. Calm, trustworthy, encouraging UX free from shame or spiritual ranking. | 2026-12-20 |
| `CD-08` | **Pilot-first MVP strategy** | Do not publish all 114 Surahs immediately. Validate end-to-end quality on a pilot first. Never present sample prototype data as verified production Quran content. | 2026-12-20 |
| `CD-09` | **Documentation language split** | Working technical and product documentation in English; final formal **Cahier des Charges** professionally written in French. | 2026-12-20 |
| `CD-10` | **Pilot #1 & Visual Benchmark #2** *(promoted from `PD-01`)* | **Pilot #1:** **Surah An-Nazi'at (79)** across **Hafs 'an Asim (Kufi — 46 verses)** and **Warsh 'an Nafi' (Madani II — 45 verses)** to stress-test multi-riwaya verse-numbering divergence immediately. **Visual Grammar Benchmark #2:** **Surah An-Naba (78)** (40 verses in both Hafs & Warsh) matching the founder's uploaded visual reference to validate shared-stem rhetorical branching (`أَلَمْ`, `لِنُخْرِجَ بِهِ`). | 2026-12-20 |
| `CD-11` | **Default learning methodology & MVP modes** *(promoted from `PD-02`)* | Default to **Thematic-First Guided Memorization** (inspired by *Al-Husun Al-Khamsah* preparation & *Rabt* linking) with **4 mandatory MVP modes**: *Learn*, *Listen & Repeat*, *Active Recall*, and *FSRS Review*. (*Quiz* & *timed drills* deferred to Phase 2 / optional toggles.) | 2026-12-20 |
| `CD-12` | **Phased beta & dual-review governance** *(from `OQ-03` Option A)* | Launch as a **free/non-commercial closed beta first**. Anchor thematic divisions in approved Arabic tafsir references (*Al-Mukhtasar fi al-Tafsir*, *Al-Tahrir wa al-Tanwir*, *Tafsir al-Sa'di*, *Tafsir Ibn Kathir*). During Alpha/Closed Beta, multi-source AI cross-review + founder approval unlocks beta content explicitly labeled *"Source-Grounded & Editorially Reviewed (Beta)"*; the **`awaiting_qualified_review` scholarly gate remains mandatory before broad public release**. Clear commercial licenses before any monetization. | 2026-12-20 |
| `CD-13` | **Planning-only execution boundary (completed & lifted)** | Specifications & French Cahier des Charges were approved first before implementation began. | 2026-12-20 |
| `CD-14` | **Mobile framework pivoted to Flutter 3.38.7 (`apps/mobile_flutter`)** | Replaced React Native/Expo (`apps/mobile` removed for repo cleanliness) with **Flutter (Dart 3.10.7)** for native HarfBuzz Arabic Uthmani shaping, 60/120 FPS Bezier-curved `CustomPainter` Mind-Map Trees, custom vector `AyahVisualCue` icons, offline KFGQPC asset bundling, and fast hot-reload debugging on Android (`Infinix_X6895B`). | 2026-12-20 |

---

## 2. Proposed / Founder-Delegated Architecture Defaults (Pending Final Pre-Dev Sign-Off)

These decisions follow the founder's instruction to select the best principal engineering defaults for the complete specification suite. They are consolidated for final approval at **Task 6 (Final Pre-Development Review)**.

| ID | Decision | Rationale | Validation Gate | Status |
| --- | --- | --- | --- | --- |
| `PD-03` | **Primary Quran text, font & tafsir sourcing strategy** | **KFGQPC** (`qurancomplex.gov.sa`) as primary source for Hafs & Warsh text/fonts; **Tanzil (CC BY 3.0)** as independent Hafs checksum oracle; **Quran Foundation API v4** selectively server-side for metadata, Hafs audio timings, and Qira'at variant matrices (strictly zero raw repo dumps & zero AI training/eval); **QUL / QuranEnc / Al-Mukhtasar (`mokhtasr.com`) / Tafsir.app** indexed for source-grounded citations only (respecting copyright of modern authored tafsirs). | Pre-import license & hash audit | Delegated Default |
| `PD-04` | **Mobile application stack** | **React Native + Expo (SDK 54/55, TypeScript, New Architecture)** with `supportsRTL: true`, `I18nManager`, and strict logical styling. | Spike 0 (RTL + Build) | Delegated Default |
| `PD-05` | **Backend, auth & orchestration stack** | **Supabase (PostgreSQL + Auth + RLS + Storage)** with Edge Functions / server-side workers handling secrets, controlled imports, and AI generation/review pipelines. | Phase 4 Security Review | Delegated Default |
| `PD-06` | **Offline-first local storage & sync** | **`expo-sqlite`** for local verified edition bundles, published maps, and user progress (supporting immediate Guest mode) + transactional Outbox queue with UUID idempotency keys syncing via `@react-native-community/netinfo`. | Integration & Conflict Tests | Delegated Default |
| `PD-07` | **Mind map rendering & deterministic layout** | **Hybrid GPU Canvas (`@shopify/react-native-skia` + Reanimated)** for smooth 60/120 FPS edges/shapes/pan/zoom paired with **OS-shaped native `<Text>` overlays** for crisp Uthmani Arabic diacritics. Precompute deterministic layouts using **ELK (`elkjs`)** in the Content Studio with responsive mobile presets (Overview vs Study). | Spike 0 (Typography & Pan/Zoom Benchmark) | Delegated Default |
| `PD-08` | **Audio playback engine** | **`expo-audio` (MIT)** as primary candidate (background playback, lock-screen controls, playlists in SDK 54/55) to avoid `react-native-track-player` v5 commercial licensing. | Spike 0 (Looping & Seeking Benchmark) | Delegated Default |
| `PD-09` | **Internal admin & review studio** | **Next.js (App Router) + TypeScript + React** web studio sharing `shared-types`, `domain`, `content-engine`, `validation`, and design tokens with mobile. | Phase 4 Architecture Review | Delegated Default |
| `PD-10` | **Spaced repetition scheduler** | **FSRS** (Free Spaced Repetition Scheduler — DSR model) tracking both thematic section units and transition (*Rabt*) boundaries, strictly separating self-reported mastery from objective active-recall scores. | Unit & Simulation Tests | Delegated Default |
| `PD-11` | **Privacy & child-safety posture** | Zero ads, zero behavioral analytics SDKs, offline-first Guest mode requiring zero PII; **neutral age screen**, **Parental Gate**, and **parent-managed cloud profiles** for children (COPPA / GDPR-K / Play Families / Apple Kids compliant). | Store Submission Audit | Delegated Default |
| `PD-12` | **Arabic UI copy register & repo hygiene** | Warm, calm, dignified Modern Standard Arabic (MSA) suitable for both youth and adults (never slang, never overly archaic). Keep the GitHub repository **private** until all third-party asset and code licenses are formally cleared. | Phase 3 Copy Review | Delegated Default |
| `PD-13` | **Cross-model AI review architecture** | Provider-agnostic LLM adapter interface on server enforcing **distinct model families** between `generator`, `independent_reviewer`, and `adversarial_challenger` (e.g., Anthropic Claude / OpenAI / Google Gemini — never identical model+prompt self-review). | Content Studio Pipeline Design | Delegated Default |
| `PD-14` | **Non-destructive visual clause branching** | Shared rhetorical stem nodes (`أَلَمْ`, `لِنُخْرِجَ بِهِ`) observed in the founder's Surah An-Naba reference are modeled as **display-layer clause projections** referencing immutable character offsets inside canonical verses—never splitting or mutating stored Quran text. | Deterministic Offset Validator | Delegated Default |
| `PD-15` | **Formal French Cahier des Charges format** | Comprehensive **engineering & institutional specification format** (suitable simultaneously for academic/PFE review, technical handoff, grant/partner presentation, and software contracting). | Task 6 Review | Delegated Default |

---

## 3. Technical Assumptions

| ID | Assumption | Validation Gate |
| --- | --- | --- |
| `TA-01` | Official KFGQPC digital datasets and fonts for Hafs and Warsh are retrievable from `qurancomplex.gov.sa` and their license terms permit our intended distribution model (free beta first; commercial review before monetization). | Legal/license review before importing assets into production. |
| `TA-02` | Verified verse-level audio (or exact millisecond verse timings) aligned precisely to **Kufi 46-verse** (Hafs) and **Madani II 45-verse** (Warsh) boundaries can be obtained and licensed for Surah An-Nazi'at (and 40-verse An-Naba). | Audio-to-edition boundary audit prior to MVP integration. |
| `TA-03` | Hybrid Skia Canvas + Native `<Text>` overlays render KFGQPC Uthmani Hafs and Warsh diacritics cleanly without clipping or detachment across target Android and iOS devices. | Spike 0: Typography & Rendering Benchmark on real hardware. |
| `TA-04` | `expo-audio` delivers low-latency verse-range looping, accurate seeking, playback-rate control, and reliable background/lock-screen controls on both iOS and Android. | Spike 0: Audio Engine Benchmark on real hardware. |
| `TA-05` | At least two distinct LLM provider APIs are provisioned server-side so independent and adversarial reviews are genuinely cross-model. | Content Studio environment setup prior to Milestone 2. |
| `TA-06` | Approved Arabic tafsir references permit citation and non-verbatim structural referencing without infringing publisher copyrights (e.g., *Al-Tahrir wa al-Tanwir*). | Legal & scholarly source registry check. |
| `TA-07` | Minimum target devices: **Android 9+ (API 28, 3 GB RAM)** and **iOS 15.1+**; offline single-Surah pack target ≤ 15 MB (standard 64 kbps audio + text + map). | Performance budget verification in Spike 0. |

---

## 4. Rejected Alternatives & Reasons

| ID | Alternative Rejected | Reason for Rejection |
| --- | --- | --- |
| `RA-01` | **Universal `surah:ayah` verse identity assuming Hafs numbering** | Broken even on Pilot #1 Surah An-Nazi'at (Hafs Kufi = 46 verses; Warsh Madani II = 45 verses). |
| `RA-02` | **Generating or repairing Quranic text with LLMs** | Unacceptable risk of orthographic, diacritic, or textual corruption. Violates `CD-06`. |
| `RA-03` | **Pure `react-native-svg` `<SvgText>` for full interactive Arabic mind maps** | Known Arabic complex shaping/diacritic positioning defects and severe pan/zoom frame drops. |
| `RA-04` | **`dagre` as the sole graph layout engine** | Restricted to basic directed flowcharts; cannot express radial, nested compound thematic groups, or structured two-sided contrasts cleanly. |
| `RA-05` | **`react-native-track-player` v5 as unexamined default** | v5 requires a paid commercial license for for-profit apps; v4 (Apache-2.0) lacks RN New Architecture support. Revisit only if `expo-audio` fails Spike 0. |
| `RA-06` | **SM-2 spaced repetition algorithm** | Rigid single ease factor causes "ease hell" on challenging verses (*Mutashabihat*) and ~20–30% higher daily review volume than FSRS. |
| `RA-07` | **Committing raw Quran Foundation API dumps to GitHub or feeding QF content into AI training/evaluation** | Directly violates Quran Foundation Developer Terms of Service. |
| `RA-08` | **Splitting canonical verse rows to create visual stem bubbles (`أَلَمْ`, `لِنُخْرِجَ بِهِ`)** | Mutating canonical verse strings breaks checksums, search, tafsir links, audio alignment, and textual integrity. Replaced by non-destructive display-layer clause projections (`PD-14`). |
| `RA-09` | **Self-certifying AI theological correctness without a scholarly gate** | Violates `CD-03` and Part 10.3. AI review is evidence of process rigor, never scholarly certification. |
