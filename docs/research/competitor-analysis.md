# AyahAtlas — Competitor & Market Analysis

> **Phase:** Phase 1 Deliverable (Covers Part 20 Doc #4)  
> **Research Date:** `2026-12-20`  
> **Rule:** Never copy competing designs; extract verified learning lessons and locate AyahAtlas's genuine differentiation.

---

## 1. Landscape Segmentation

The Quran learning market divides into **five distinct product categories**:

1. **AI Voice Verification Tools** (*Tarteel AI*)
2. **Digital Mushaf & Reference Libraries** (*Quran.com*, *Ayat KSU*)
3. **Revision Planners & Curriculum Apps** (*Ayati*, *Moddakir*)
4. **Contemplation & Tafsir Companions** (*Wahy*)
5. **Static / Lightweight Thematic Mind Map Apps** (*Quran Mind Map*, *المصحف التفصيل الموضوعي*, *مصحف البيان*, plus social-media posters like the Surah An-Naba image)

---

## 2. Detailed Feature Comparison Matrix

| Dimension | Tarteel AI | Quran.com | Ayat (KSU) | Ayati (Revision Planner) | Moddakir | Wahy | Thematic / Mind Map Apps | **AyahAtlas Target** |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| **Interactive Surah Mind Maps** | No | No | No | No | No | Partial outlines | Static / limited | **Yes — Overview + Study + Shared-stem hubs** |
| **Semantic Relationship Edges** | No | No | No | No | No | Prose only | Rare / decorative | **Yes — 9 typed semantic relations** |
| **Guided Section Memorization** | Verse-level hide | Repeat loops | Repeat loops | Manual tracking | Curriculum tasks | No | No | **Yes — Thematic chunking + *Rabt*** |
| **Active Recall Exercises** | Live voice check | No | No | Self-audit recording | Human teacher test | No | No | **Yes — Progressive hide, cloze, next-verse** |
| **Adaptive Spaced Repetition** | Basic mistakes log | No | No | 6-level Pipes (rubu') | Schedule-based | No | No | **Yes — FSRS (section + transition edges)** |
| **Multi-Riwaya (Hafs + Warsh)** | Primarily Madani/Indo-Pak | Core Hafs + Qira'at resources | Broad Mushaf options | **Strong Warsh focus** | Multi-track | Hafs-centric | Mostly Hafs | **Yes — Native edition-aware core** |
| **Audio Looping & Offline** | Cloud AI needs internet | **Excellent gapless offline** | **Excellent offline** | Local self-recording | Online classes | Partial | Rarely integrated | **Yes — Edition-verified offline audio** |
| **Child / Beginner Accessibility** | Moderate | Moderate | Low (academic) | Low (self-directed) | High (guided) | Moderate | Moderate | **Yes — Adaptive complexity + zero-PII Guest** |
| **Pricing / Friction** | Paid Premium for AI | 100% Free | 100% Free | Free | Service-based | Free/Freemium | Mostly Free | **Free Closed Beta; no ads** |

---

## 3. Product-by-Product Takeaways

### 3.1 Tarteel AI
- **What it does well:** Market leader in voice-driven *Hifz* mistake detection, word-level error logs, and hidden-ayah testing.
- **Limitations:** Best features require paid subscription; cloud speech recognition prevents fully offline voice checking; cannot reliably diagnose subtle physical *makharij* errors; offers **no visual thematic organization**.
- **Lesson for AyahAtlas:** Don't compete on AI voice recognition prematurely. Deliver **offline-friendly visual comprehension and active recall** first—complementing Tarteel rather than cloning it.

### 3.2 Quran.com (& Quran Foundation Ecosystem)
- **What it does well:** Gold-standard open-source usability, 80+ translations, gapless audio repeat controls, offline packs, and crisp typography.
- **Limitations:** Optimized for *reading and lookup*, not structured memorization, active recall, or spaced repetition.
- **Lesson for AyahAtlas:** Match its audio-player calm ergonomics and offline reliability; differentiate through structural mind maps and FSRS.

### 3.3 Ayat (King Saud University)
- **What it does well:** Deep scholarly trust, offline stability, side-by-side classical tafsirs, strong reciter library.
- **Limitations:** Academic, text-dense UX; zero visual mind mapping; intimidating for children and beginners.
- **Lesson for AyahAtlas:** Adopt Ayat's scholarly integrity standard in our backend governance while presenting a far calmer, modern mobile UI.

### 3.4 Ayati (Quran Revision Planner)
- **What it does well:** Strong Warsh support (*rubu'* granularity), 6-level spaced-repetition concept, local recording playback for self-auditing.
- **Limitations:** No visual Surah structure, no guided initial memorization, relies entirely on manual error logging.
- **Lesson for AyahAtlas:** Validates real demand for **Warsh-first revision discipline**—strengthens our `CD-10` Hafs + Warsh launch decision.

### 3.5 Moddakir
- **What it does well:** Connects students with certified teachers (*Ijazah*) and enforces disciplined daily *awrad*.
- **Limitations:** Operational/human-service model; no interactive visual semantic maps.
- **Lesson for AyahAtlas:** Position AyahAtlas as a **great preparation companion** before a student recites to a teacher or *halaqah*.

### 3.6 Wahy & Existing Mind Map Apps / Social Posters
- **What they do well:** Meet intense learner hunger for *understanding the whole Surah* (proven by widespread sharing of Arabic Surah mind-map images on TikTok/Instagram/YouTube, like the founder's Surah An-Naba reference).
- **Limitations:** Social posters shrink entire Surahs into unreadable images; dedicated mind-map apps lack interactive mobile study ergonomics, audio synchronization, active recall, multi-riwaya precision, and FSRS scheduling.
- **Lesson for AyahAtlas:** Borrow the proven **visual-memory anchors** (RTL flow, color-coded axes, shared rhetorical hubs, ayah badges) while fixing readability, interactivity, canonical integrity, and retention science.

---

## 4. Opportunities Matrix for AyahAtlas

| Opportunity | Impact | Defensibility | How AyahAtlas Captures It |
| --- | --- | --- | --- |
| **Interactive Visual *Rabt*** | Very High | High | First-class typed semantic connections linking sections & verse transitions |
| **Warsh Native Quality** | High | High | Accurate Madani II numbering (`45` in An-Nazi'at), KFGQPC Warsh font, verified Warsh audio |
| **Zero-Friction Child & Beginner Entry** | High | Medium | Offline Guest mode + simplified visual complexity toggle |
| **Source-Grounded Editorial Trust** | Very High | High | Transparent tafsir citations + dual review status badges (`Beta` vs `Scholar-Certified`) |
| **Offline-Complete Memorization** | High | Medium | Single downloadable Surah pack (text + map + font + audio) inside `expo-sqlite` |
