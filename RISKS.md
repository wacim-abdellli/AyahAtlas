# AyahAtlas — Risk Register

> **Last Updated:** `2026-12-20`  
> **Rating Scale:** Severity (`Critical` / `High` / `Medium` / `Low`) × Likelihood (`High` / `Medium` / `Low`).

---

## Summary Matrix

| ID | Risk | Severity | Likelihood | Owner / Area | Status |
| --- | --- | --- | --- | --- | --- |
| `R-01` | Cross-riwaya verse-numbering divergence | **Critical** | High | Data Model / Content | Active — Architecture Mitigated |
| `R-02` | Warsh audio verse-boundary mismatch | **Critical** | High | Audio / Content Import | Active — Audit Required |
| `R-03` | Source licensing & API ToS violations | **High** | Medium | Legal / Governance | Active — Audit Required |
| `R-04` | AI thematic hallucination or illusory self-review | **Critical** | High | AI Pipeline / Scholarly | Active — Workflow Mitigated |
| `R-05` | Arabic Uthmani diacritic clipping or shaping defects | **High** | High | Mobile UI / Rendering | Active — Spike Planned |
| `R-06` | Mobile mind-map illegibility or pan/zoom lag | **High** | Medium | UX / Mind Map Engine | Active — Spike Planned |
| `R-07` | Audio engine looping, seeking, or background gaps | **Medium** | Medium | Mobile Audio | Active — Spike Planned |
| `R-08` | Child privacy & App Store/Play Store rejection | **High** | Medium | Privacy / Compliance | Active — Policy Mitigated |
| `R-09` | Offline-to-online sync conflicts | **Medium** | Medium | Backend / SQLite | Active — Design Mitigated |
| `R-10` | Scope creep before validating pilot value | **Medium** | High | Product Management | Active — MVP Gated |
| `R-11` | Visual clause-splitting corrupting canonical verse text | **Critical** | Medium | Mind Map Engine / Content | Active — `PD-14` Mitigated |
| `R-12` | Over-reliance on AI self-review without external scholarly gate | **Critical** | Medium | Governance / Product | Active — `CD-12` Mitigated |

---

## Detailed Risk Analysis & Mitigations

### `R-01` — Cross-Riwaya Verse-Numbering Divergence *(Critical / High)*
- **Description:** Verse counting (*‘Ad al-Ay*) differs between reading traditions. Even in the pilot candidate **Surah An-Nazi'at**, Hafs 'an Asim (Kufi) has **46 verses** while Warsh 'an Nafi' (Madani II) has **45 verses** (notably differing on whether `فَأَمَّا مَنْ طَغَى` ends a verse). Assuming a universal `79:37` key silently corrupts text references, map attachments, audio sync, and user progress.
- **Mitigation:**
  - Use edition-scoped verse identifiers (`edition_id`, `surah_number`, `verse_number_in_edition`, immutable `verse_uid`).
  - Maintain explicit `verse_edition_alignment` span records mapping equivalent textual spans across editions.
  - Enforce deterministic validators verifying 100% contiguous coverage of every edition attached to a mind map version.

### `R-02` — Warsh Audio Verse-Boundary Mismatch *(Critical / High)*
- **Description:** Third-party verse-by-verse Warsh MP3 collections (e.g., EveryAyah) may split recordings using Kufi 6,236-verse boundaries rather than Madani II 6,214-verse boundaries. Pairing a Kufi-sliced audio track with Madani II text causes silent drift or abrupt mid-verse cuts.
- **Mitigation:**
  - Never infer alignment from filenames, file counts, or durations.
  - Run a mandatory pre-import audit comparing exact file counts, recitation stops, and millisecond timestamps against the target edition's canonical verse endings.
  - Block publication of any audio edition lacking verified alignment metadata; display clear unavailability notices rather than falling back to another riwaya.

### `R-03` — Source Licensing & API ToS Violations *(High / Medium)*
- **Description:** Quran Foundation Developer Terms prohibit redistributing raw API data (including committing API dumps to public GitHub repos) and strictly prohibit using Quran Foundation content to train, fine-tune, or evaluate AI/ML models. KFGQPC assets forbid modifying glyphs/text or reselling raw datasets/fonts. Community audio hubs often lack explicit commercial licenses.
- **Mitigation:**
  - Maintain a **Provenance & License Registry** entry for every imported text edition, font, tafsir reference, and audio pack.
  - Source canonical Hafs/Warsh text and fonts directly from KFGQPC (cross-checking Hafs against Tanzil CC BY 3.0) rather than redistributing Quran Foundation dumps.
  - Verify Quran Foundation ToS legal posture before passing any QF-sourced content into LLM inference; prefer KFGQPC/Tanzil/approved tafsir references for AI drafting workflows.
  - Keep raw licensed datasets out of public Git repositories; obtain written permissions before monetizing audio streams/downloads.

### `R-04` — AI Thematic Hallucination or Illusory Self-Review *(Critical / High)*
- **Description:** Language models can fabricate tafsir claims, invent unjustified connections between verses, or falsely approve their own drafts when asked to review repeated outputs from the same model.
- **Mitigation:**
  - Require every substantive thematic proposal to cite an approved scholarly source or be explicitly flagged as an editorial hypothesis.
  - Run deterministic code validators (coverage, edition integrity, hashes, graph connectivity, orphan nodes) **before** AI review.
  - Use genuinely distinct models/providers for independent review (Step 4) and adversarial second review (Step 5), logging model IDs, prompt versions, and source versions.
  - Enforce explicit publication gates requiring both **founder approval** and **qualified scholarly review** (`awaiting_qualified_review` → `approved` → `published`).

### `R-05` — Arabic Uthmani Diacritic Clipping or Shaping Defects *(High / High)*
- **Description:** Complex Arabic Uthmani diacritics (stacked harakat, superscript alef, maddah, waqf marks) can detach, overlap, or clip on Android/iOS, especially inside `<SvgText>` or unconfigured Skia paragraph pipelines.
- **Mitigation:**
  - Execute a dedicated **Typography & Rendering Spike (ADR-002)** on real iOS and Android devices using official KFGQPC Hafs and Warsh fonts before building production screens.
  - Favor OS-shaped native `<Text>` overlays atop GPU-rendered Skia canvas connections/cards until Skia's HarfBuzz/ICU shaping is proven spotless across all target devices.

### `R-06` — Mobile Mind-Map Illegibility or Pan/Zoom Lag *(High / Medium)*
- **Description:** Displaying an entire Surah map with full Arabic verses on a small phone screen produces unreadable micro-text and laggy gestures.
- **Mitigation:**
  - Enforce the dual **Overview / Study** architecture: Overview displays concise thematic blocks and semantic links; Study zooms into one section at a time with full readable verses and controls.
  - Precompute deterministic layouts with **ELK (`elkjs`)** in the Content Studio with dedicated mobile viewport presets rather than running heavy layout engines on the phone UI thread.
  - Benchmark 60 FPS pan/zoom on low/mid-tier Android hardware.

### `R-07` — Audio Engine Looping, Seeking, or Background Gaps *(Medium / Medium)*
- **Description:** Memorization requires tight ayah-range looping, millisecond seeking, playback speed changes, and reliable background/lock-screen controls. `expo-audio` is newer and must be validated against these demands; `react-native-track-player` v5 introduces commercial licensing costs.
- **Mitigation:**
  - Run a focused **Audio Engine Spike** on real iOS + Android hardware testing range looping, background continuity, gapless verse transitions, and speed pitch before locking `PD-08`.

### `R-08` — Child Privacy & App Store/Play Store Rejection *(High / Medium)*
- **Description:** Because children are part of the confirmed target audience (`CD-01`), collecting PII, device identifiers, or using uncertified analytics/ad SDKs triggers COPPA (US <13), GDPR-K (EU/UK 13–16), Google Play Families Policy, and Apple Kids Category violations.
- **Mitigation:**
  - Zero ads and zero behavioral tracking/fingerprinting SDKs.
  - Offline-first Guest mode requiring no account or personal data to learn.
  - If cloud accounts are offered for minors: implement a neutral age screen, Parental Gate, parent-managed accounts, and verifiable parental consent prior to collecting PII.

### `R-09` — Offline-to-Online Sync Conflicts *(Medium / Medium)*
- **Description:** Learners studying offline on multiple devices can generate divergent revision schedules or progress updates.
- **Mitigation:**
  - Model exercise attempts and session logs as append-only event records with client-generated UUID idempotency keys.
  - Persist offline mutations in a transactional `expo-sqlite` Outbox queue; recompute derived FSRS scheduling state deterministically upon sync.

### `R-10` — Scope Creep Before Validating Pilot Value *(Medium / High)*
- **Description:** Attempting to build 114 Surahs, public web apps, voice-recognition Tajweed grading, or full gamification before validating Surah An-Nazi'at risks delaying launch and diluting quality.
- **Mitigation:**
  - Enforce explicit Pilot Acceptance Criteria gated on Surah An-Nazi'at (+ An-Naba visual grammar benchmark) across approved riwayat before expanding content volume or secondary features.

### `R-11` — Visual Clause-Splitting Corrupting Canonical Verse Text *(Critical / Medium)*
- **Description:** Reference mind maps (such as the founder's Surah An-Naba image) visually split a single verse across a shared rhetorical hub (e.g., `لِنُخْرِجَ بِهِ` branching into `حَبًّا وَنَبَاتًا` and `وَجَنَّاتٍ أَلْفَافًا`, or `أَلَمْ` spanning verses 6–8). Implementing this by splitting stored verse strings breaks checksums, search, tafsir citations, and audio sync.
- **Mitigation:**
  - Enforce `PD-14`: canonical verse records remain 100% immutable. Visual stem/clause nodes store read-only **Unicode grapheme/code-point span references** (`canonical_verse_uid`, `start_offset`, `end_offset`, `display_role`) validated deterministically to reassemble the exact canonical verse string with zero missing or altered characters.

### `R-12` — Over-Reliance on AI Self-Review Without External Scholarly Gate *(Critical / Medium)*
- **Description:** Treating repeated AI reviews as equivalent to qualified Islamic scholarly verification undermines religious trust and violates `CD-03`.
- **Mitigation:**
  - Use multi-source tafsir grounding + cross-model adversarial review + founder review strictly for **Alpha / Closed Beta**, visibly labeled *"Source-Grounded & Editorially Reviewed (Beta)"*.
  - Keep `awaiting_qualified_review` as a hard database check constraint blocking promotion to public `published` status without a recorded qualified scholarly sign-off (`CD-12`).
