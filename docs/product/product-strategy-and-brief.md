# AyahAtlas — Product Strategy & Product Brief

> **Phase:** Phase 1 Deliverable (Covers Part 20 Docs #2 & #3)  
> **Last Updated:** `2026-12-20`  
> **Status:** Complete Specification — Pending Final Pre-Development Sign-Off (Task 6)

---

## 1. Product Brief (One-Page Executive Summary)

| Field | Specification |
| --- | --- |
| **Product Name** | **AyahAtlas** / **أطلس الآيات** |
| **Category** | Visual Quran memorization (*Hifz*), active recall & spaced-revision mobile platform |
| **Core Thesis** | Learners retain Quran far better when they **see and understand a Surah's thematic architecture first**, then connect that visual map directly to audio repetition, active recall, and adaptive revision. |
| **Initial Platform** | Mobile-first native **iOS & Android** app (React Native + Expo, TypeScript) |
| **Secondary Platform** | Internal **Next.js** Content & Review Studio (shared domain/validation packages) |
| **Future Platform** | Public responsive web learning platform (Phase 3 after mobile validation) |
| **Primary Language** | **Arabic (`ar`, full RTL)** — i18n-ready for English (`en`) and French (`fr`) |
| **Reading Traditions** | Multi-riwaya architecture from day one. Launch pilot: **Hafs 'an Asim (Kufi)** & **Warsh 'an Nafi' (Madani II)**. |
| **Pilot & Benchmark** | Pilot #1: **Surah An-Nazi'at (79)** (`46` / `45` verses); Visual Grammar Benchmark #2: **Surah An-Naba (78)** (`40` verses). |
| **Release Posture** | Free, ad-free, non-commercial **Closed Beta** first; scholarly publication gate mandatory prior to broad public release. |

---

## 2. Strategic Positioning & Differentiation

### 2.1 Market Whitespace
Learners currently juggle 3–4 disconnected tools: a Mushaf app (Quran.com / Ayat), a static thematic diagram on social media (TikTok/PDFs like the Surah An-Naba poster), a voice checker (Tarteel), and a revision tracker (Ayati / spreadsheet). **No mainstream product turns source-grounded, interactive, multi-riwaya mind maps directly into a complete memorization and revision workflow.**

### 2.2 Positioning Statement
> *For visual Quran learners, beginners, parents, and serious Hifz students memorizing in Hafs or Warsh who struggle to connect verses and retain transitions, **AyahAtlas (أطلس الآيات)** is a calm, mobile-first memorization platform that transforms verified Surah structures into interactive mind maps wired directly to audio, active recall, and FSRS revision—unlike static diagram posters or plain Mushaf readers.*

### 2.3 Strategic Guardrails (What Makes Us Defensible)
1. **Structural & Scholarly Trust:** Immutable KFGQPC-verified text + tafsir-cited mind maps + dual AI/human review + explicit scholarly gate (`CD-03`, `CD-06`).
2. **True Multi-Riwaya Excellence:** Serving **Warsh** learners in North/West Africa and Europe with first-class Madani II numbering, font rendering, and verified audio—not as an afterthought.
3. **Cognitive Loop Integration:** Every node on the map is *actionable* (play verse, loop section, hide text, test next verse, schedule review).
4. **Zero-Friction, Dignified UX:** Offline-first Guest mode, zero ads, zero shame-based streaks, calm typography designed for long study sessions.

---

## 3. Core Product Loop

```mermaid
flowchart LR
    A["1. Visual Organization\n(Overview & Study Map)"] --> B["2. Guided Memorization\n(Listen, Read, Repeat, Rabt)"]
    B --> C["3. Active Recall\n(Progressive Hide, Cloze,\nNext-Verse Transition)"]
    C --> D["4. Long-Term Revision\n(FSRS Schedule &\nWeak-Transition Targeting)"]
    D -. "Highlights weak sections\ndirectly on the map" .-> A
```

**Why this loop compounds:** When a learner struggles on a verse transition (*Rabt*) during Active Recall, AyahAtlas flags **that exact edge/node on the mind map** and brings it forward in FSRS Review—linking spatial memory back to corrective practice.

---

## 4. Phased Product Strategy & Feature Boundaries

| Capability | Phase 1: MVP Closed Beta *(In Scope)* | Phase 2: Public Launch & Growth | Phase 3: Scale & Ecosystem |
| --- | --- | --- | --- |
| **Content** | Surah An-Nazi'at (79) + An-Naba (78) | Full Juz Amma (37 Surahs) + popular Surahs (Al-Mulk, Al-Kahf, Yasin) | Full 114 Surahs |
| **Riwayat** | Hafs 'an Asim (Kufi) & Warsh 'an Nafi' (Madani II) | Evaluate Qaloon 'an Nafi' & Shu'bah 'an Asim | Additional verified riwayat with licensed audio |
| **Mind Map Modes** | Overview + Study + Linear Reading toggle + Shared-stem projections | Custom learner notes & personal bookmark pins | Comparative cross-Surah thematic atlas |
| **Learning Modes** | *Learn*, *Listen & Repeat*, *Active Recall*, *FSRS Review* (`CD-11`) | Optional *Quiz* & timed drills, *Mutashabihat* links | Audio-guided hands-free review |
| **Audio** | Edition-matched verse/range looping, repeat count, speed, background, offline download | Multiple reciters per riwaya, finer word-level highlight | Community/teacher custom audio playlists |
| **Accounts & Privacy** | Offline-first **Guest mode** + optional adult email/password sync; Parental Gate | Parent-managed child profiles (COPPA/GDPR-K VPC) | Teacher / *Halaqah* companion view |
| **Languages** | Arabic (`ar`, RTL) UI; EN/FR i18n keys wired | English (`en`) & French (`fr`) UI localization | Additional languages + licensed translations |
| **Governance** | Internal Next.js Studio v1 + AI review pipeline + Founder Beta Gate | Multi-scholar workflow + *Ijazah* verification badges | Open community error-reporting workflow |

---

## 5. North Star & Pilot KPIs (Privacy-Respecting, Non-Tracking)

AyahAtlas avoids intrusive behavioral analytics (`PD-11`). Metrics come from **opt-in beta feedback** and **aggregated anonymous session completion events** (no PII, no third-party tracking SDKs):

| Category | Metric | Pilot Target (Closed Beta) |
| --- | --- | --- |
| **Content Integrity** | Textual/checksum or cross-riwaya mismatch incidents | **0** (hard blocker) |
| **Audio Accuracy** | Verified boundary alignment on all pilot Surah audio tracks | **100%** |
| **Comprehension & UX** | % of beta testers reporting the Overview map helped them understand the Surah before memorizing | **≥ 85%** |
| **Activation** | % of first-time testers completing `Overview → Study → 1 Active Recall attempt` within first session | **≥ 65%** |
| **Core Loop Completion** | % of learners returning for a scheduled FSRS review within 7 days | **≥ 45%** |
| **Performance** | Map pan/zoom frame rate on mid-range Android (API 28+, 3 GB RAM) | **≥ 55–60 FPS** |
| **Accessibility & Clarity** | Readability score for Arabic Uthmani diacritics across small phones (360 dp wide) | **Zero clipping / overlap** |

---

## 6. Sustainability & Future Monetization Posture (Post-Beta)

During **Alpha & Closed Beta (`CD-12`)**, AyahAtlas is **100% free and ad-free**. Before introducing any future revenue model, the team will:
1. Keep **core Quran text, basic reading, and essential memorization free**.
2. Avoid intrusive or inappropriate ads permanently (respecting both Quranic dignity and child-safety policies).
3. Audit and clear **commercial redistribution licenses** for every font, text edition, audio pack, and tafsir citation prior to launching optional supporter tiers or advanced family/teacher plans.
