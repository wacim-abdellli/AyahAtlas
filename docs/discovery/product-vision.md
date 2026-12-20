# AyahAtlas (أطلس الآيات) — Product Vision & Executive Understanding

> **Phase:** Discovery & Planning (Task 1 Deliverable)  
> **Last Updated:** `2026-12-20`

---

## 1. Executive Understanding

**AyahAtlas (أطلس الآيات)** is a mobile-first, Arabic-first Quran memorization and visual learning platform designed to solve a fundamental gap in how most learners memorize the Quran today.

Traditional digital apps excel at displaying Mushaf pages, streaming recitations, or tracking page counts—yet leave learners to memorize long sequences of verses line by line without seeing how a Surah's ideas unfold, contrast, and lock together. Meanwhile, printed or static Quran mind-map posters spark insight, but fail on mobile screens, cannot play synchronized audio, cannot hide verses for active recall, and cannot schedule revision.

AyahAtlas bridges both worlds: it transforms **verified, source-grounded, human- and scholarly-reviewed Surah structures** into **interactive mobile mind maps** that are directly wired into **guided memorization, active recall, and long-term spaced revision**—built from day one to honor multiple canonical reading traditions (*riwayat*).

---

## 2. The Problem We Solve

1. **Fragmented Memorization:** Memorizing verses solely as sequential lines increases forgetting at thematic transitions (*Rabt*), where learners pause because they cannot recall "what comes next."
2. **Passive Visual Aids:** Static PDF/image mind maps squeeze an entire Surah into tiny Arabic text that is unreadable on smartphones and disconnected from recitation, hiding, or self-testing.
3. **Hafs-Only Assumptions:** Most modern apps hardcode a single reading tradition (Hafs 'an Asim / Kufi numbering), alienating Warsh, Qaloon, and other learners—or worse, silently mixing mismatched numbering, text, and audio.
4. **Trust & Integrity Risk in AI Content:** Unchecked AI tools hallucinate religious interpretations, misquote verses, or invent decorative connections unsupported by tafsir.

---

## 3. Central Value Proposition — Four Interconnected Experiences

Every product decision in AyahAtlas exists to strengthen at least one of four tightly coupled experiences:

| Pillar | What the User Does | How It Strengthens the Loop |
| --- | --- | --- |
| **1. Visual Organization** | Explores a Surah's thematic architecture in **Overview** (themes, sections, semantic relationships) and **Study** (one readable section at a time). | Builds a durable mental schema *before* rote repetition begins. |
| **2. Guided Memorization** | Learns verses and meaningful thematic groups with synchronized audio, repetition counters, and logical transition prompts (*Rabt*). | Anchors every new verse inside its surrounding narrative, argument, or contrast. |
| **3. Active Recall** | Progressively hides Arabic text, recalls sequences, completes missing passages, identifies the next verse, and self-assesses. | Converts familiarity into retrievable memory and reveals exact weak transitions. |
| **4. Long-Term Revision** | Receives personalized, calm revision plans distinguishing objective recall scores from self-reported mastery. | Prevents decay through adaptive spaced repetition without guilt, streaks-shame, or spiritual ranking. |

---

## 4. What AyahAtlas Is NOT

To protect focus and integrity, AyahAtlas explicitly avoids becoming:
- A generic Quran reader with a decorative, non-functional diagram attached.
- A gamified streak/leaderboard app that pressures or ranks learners spiritually.
- An automated AI tafsir generator publishing unreviewed religious interpretations.
- A Tajweed pronunciation corrector or voice-assessment tool (unless a rigorously tested and validated system is commissioned in a future phase).
- A copy of existing Mushaf apps or static poster styles.

---

## 5. Inclusive Audience & Adaptive Presentation

AyahAtlas serves **all memorizers** (`CD-01`) by adapting **scaffolding and visual complexity**, never by altering the Quranic text itself:

| Learner Profile | Adaptive Experience |
| --- | --- |
| **Children** | Simpler Overview depth, larger touch targets, calm visual grouping, shorter learning units, audio-first guidance, and strict child-safe privacy defaults (no ads/tracking; Guest-first). |
| **Beginners & Struggling Memorizers** | Guided step-by-step section flow, clear thematic cues, gentle progressive text hiding, smaller verse chunks, and frequent transition (*Rabt*) prompts. |
| **Adults & Regular Learners** | Balanced Overview + Study switching, customizable session length and repetition counts, clear daily revision list. |
| **Advanced Hifz Students** | Compact high-density thematic maps, fast recall/transition drills, multi-riwaya switching, and precise FSRS-scheduled maintenance targeting weak boundaries. |

---

## 6. Confirmed Product Pillars (Summary)

Full records and IDs live in [PROJECT_DECISIONS.md](../../PROJECT_DECISIONS.md):
- Arabic primary interface with full RTL, accurate typography/diacritics, and EN/FR-ready i18n (`CD-02`).
- AI-assisted drafting with mandatory code validation, independent AI review, founder inspection, and qualified scholarly review prior to publication (`CD-03`).
- Mobile-first launch (iOS & Android), then internal web content studio, then public web app sharing one core architecture (`CD-04`).
- Foundational multi-riwaya architecture with edition-aware identities and zero silent fallbacks (`CD-05`, `CD-06`).
- Pilot-first MVP validation before scaling to all 114 Surahs (`CD-08`).
- English working documentation and formal French **Cahier des Charges** (`CD-09`).

---

## 7. Why Surah An-Nazi'at (Surah 79) Is an Ideal Pilot Candidate

Pending founder confirmation (`OQ-01`), **Surah An-Nazi'at** is an exceptionally strong pilot because it stress-tests every core requirement of AyahAtlas in a manageable 45/46-verse chapter:

1. **Rich, Non-Uniform Thematic Structure:** Naturally combines oath sequences, a vivid resurrection scene, a chronological prophetic narrative (Musa & Fir'awn), a cosmic creation argument, a two-group moral contrast (parallel side-by-side!), and a closing Q&A on the Hour.
2. **Real Multi-Riwaya Numbering Test:** Exercises genuine *‘Ad al-Ay* divergence immediately—**46 verses** in Hafs 'an Asim (Kufi) vs **45 verses** in Warsh 'an Nafi' (Madani II)—proving our architecture handles edition-specific numbering from day one rather than patching it later.
3. **Ideal Session Length:** Short enough for a beta learner to complete end-to-end memorization and recall cycles in days, yet rich enough to validate Overview vs Study navigation, semantic relationship lines, audio alignment, and FSRS scheduling.

---

## 8. Pilot Validation Success Criteria (Proposed)

Before expanding beyond the pilot Surah, the MVP must demonstrate:
1. **100% textual and edition integrity** verified against authoritative sources with SHA-256 checksums and zero cross-riwaya leaks.
2. **Completed governance trail** (deterministic checks + cross-model AI reviews + founder approval + scholarly approval) for the pilot map version.
3. **Verified audio alignment** matching the exact selected edition's verse boundaries with clear fallback messaging if unavailable.
4. **Legible Arabic Uthmani rendering & smooth pan/zoom** verified on real small and large iOS/Android devices in both light and dark themes.
5. **Working end-to-end loop** offline and online: Overview → Study → Listen/Repeat → Active Recall → Local Progress → FSRS Revision → Safe Cloud Sync.
