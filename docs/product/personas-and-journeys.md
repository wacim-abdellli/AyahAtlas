# AyahAtlas — User Personas & Core Journeys

> **Phase:** Phase 1 Deliverable (Covers Part 20 Docs #5 & #6)  
> **Last Updated:** `2026-12-20`

---

## 1. Primary Personas (Serving the Confirmed Audience Spectrum `CD-01`)

### Persona 1 — Youssef, 10 (Child Learner + Parent Nadia, 36)
- **Context:** Memorizing Juz Amma at home after school in Warsh 'an Nafi' (North Africa). Easily overwhelmed by walls of small text.
- **Goals:** Understand the story/imagery of a Surah so it feels memorable and joyful; listen and repeat short chunks.
- **Pain Points:** Gets stuck at transitions between stories and verses; parents distrust apps with ads, popups, or chat features.
- **Adaptive Profile (`simple`):** Reduced Overview node depth, larger touch targets (≥ 48 dp), friendly concrete icons (mountain, sun, rain), short 2–4 ayah groups, audio-first flow, **local-only Guest mode** behind a Parental Gate for settings/downloads.
- **Key Need:** Calm encouragement, zero pressure, zero ads, accurate **Warsh** text & audio.

### Persona 2 — Amina, 27 (Adult Beginner / Returning Learner)
- **Context:** Works full-time; wants to memorize Surah An-Nazi'at and An-Naba accurately during 15-minute evening sessions. Prefers Hafs 'an Asim.
- **Goals:** Grasp the "big picture" before memorizing so verses stick in order; know exactly what to review tomorrow.
- **Pain Points:** Memorizes lines in isolation, forgets them a week later; abandons apps that demand immediate sign-up or shame her for breaking a streak.
- **Adaptive Profile (`standard`):** Balanced Overview + Study views, 10–15 min daily session preset, progressive text hiding, clear FSRS "Today's Review" card without streak-shaming.
- **Key Need:** A clear, calm path from *understanding* → *listening* → *recalling* → *retaining*.

### Persona 3 — Tariq, 42 (Struggling / Visual Memorizer)
- **Context:** Has tried memorizing several times using printed Mushafs and YouTube videos; learns visually and loves Arabic mind-map posters, but finds them unreadable on his phone.
- **Goals:** Finally memorize a full Surah without freezing at section transitions (*Rabt*).
- **Pain Points:** Confuses similar verses and jumps between sections; frustrated by tiny zoomed-out PDFs and silent disconnects between audio and written verses.
- **Adaptive Profile (`standard` + visual cues on):** Emphasizes **Path Highlighting**, **Shared-Stem Hubs** (`أَلَمْ`, `لِنُخْرِجَ بِهِ`), **Next-Verse transition prompts**, and gentle word-by-word cloze hiding.
- **Key Need:** Crisp visual hierarchy and frequent section-bridge (*Rabt*) practice.

### Persona 4 — Khadija, 22 (Advanced Hifz Student / Regular Learner)
- **Context:** Already memorized 10+ Juz in Warsh 'an Nafi' (also studies Hafs differences). Prepares daily before reciting to her *mu'allimah*.
- **Goals:** Pinpoint weak boundaries (*Rabt*), drill transitions fast, and verify retention objectively rather than assuming she knows a Surah.
- **Pain Points:** Most apps treat Warsh as a second-class skin over Hafs numbering; basic trackers can't distinguish "I think I know it" from "I actually recalled it under hidden text."
- **Adaptive Profile (`advanced`):** Compact thematic map density, fast keyboard/tap recall mode, side-by-side **objective vs self-reported mastery** metrics, multi-riwaya switcher (with zero silent fallback), FSRS intervals tuned to overdue/weak transitions.
- **Key Need:** Speed, accuracy, Warsh textual/numbering integrity, and objective recall feedback.

### Persona 5 — Internal Persona: Wacim (Founder & Product Reviewer) + Qualified Scholar
- **Context:** Reviews AI-proposed Surah mind maps inside the desktop Next.js **Content & Review Studio**.
- **Goals:** Inspect themes, citations, deterministic validation results, cross-model AI critiques, and layout positions—then approve (for Beta) or route to a qualified scholar (for Public certification).
- **Key Need:** Clear side-by-side diff, read-only canonical Quran text lock, audit trail, zero accidental publication of unreviewed maps.

---

## 2. Adaptive Presentation Matrix (Zero Text Alteration!)

| Setting | `simple` (Child / Beginner) | `standard` (Default Adult) | `advanced` (Hifz Student) |
| --- | --- | --- | --- |
| **Canonical Quran Text** | **Identical verified text** | **Identical verified text** | **Identical verified text** |
| **Overview Map Depth** | Main Themes + Top Sections only | Themes + Sections + Key Relations | Full Hierarchy + Cross-links + *Rabt* badges |
| **Visual Cues / Icons** | On (subtle thematic anchors) | Optional (on by default) | Minimal / off by default |
| **Default Chunk Size** | 2–3 verses | 1 thematic subsection (3–6 verses) | Full thematic section (5–12 verses) |
| **Recall Progression** | First-word hint → full hide | Fade → cloze → next-verse → full hide | Instant full hide + rapid transition drill |
| **Touch Target Minimum** | ≥ 52 dp | ≥ 48 dp | ≥ 44 dp |

---

## 3. End-to-End User Journeys

### Journey A — First Launch to First Memorized Section (Amina, Guest Mode)
1. **Splash → Welcome** (`ar` RTL, calm aesthetic, brief 2-card visual method intro).
2. **Riwaya Selection:** Explicit choice card (**حفص عن عاصم — العد الكوفي** vs **ورش عن نافع — العد المدني الأخير**), showing exact sample verse count notice (*Surah An-Nazi'at: 46 vs 45*).
3. **Optional Learning Profile:** Choose goal (*Explore & Understand* / *Memorize New Surah* / *Revise*), level (`simple` / `standard` / `advanced`), and daily time (5 / 10 / 20 min). **Skip** button visible; **no account required**.
4. **Home Dashboard:** Clean welcome card featuring Pilot Surah **An-Nazi'at** with clear *"Start Visual Overview"* CTA and transparent beta review badge.
5. **Mind Map Overview:** Sees 5 color-coded thematic arcs connected sequentially (plus side-by-side contrast for *Two Destinies*). Taps Arc 1 (*Oaths by the Angels*).
6. **Mind Map Study View:** Smooth focus into Arc 1 with crisp KFGQPC text, theme cue, tafsir citation drawer, and docked audio bar.
7. **Listen & Repeat:** Plays Arc 1 ×3 with synchronized verse highlight and comfortable 0.9×/1.0× speed.
8. **Active Recall:** Toggles **Hide Text** → taps through verses recalling aloud → tests **Cloze** & **Next Verse** → marks calm self-assessment (*Needs practice / Getting there / Confident*).
9. **Summary & Next Step:** Celebrates calmly without pressure, saves progress locally to `expo-sqlite`, and schedules Arc 1's first FSRS review. Optional banner: *"Want to sync progress across devices? Create a free account later."*

### Journey B — Switching Riwaya Safely (Khadija, Warsh ↔ Hafs)
1. Opens **Settings → Reading Tradition (الرواية)** or switches directly from Surah Detail header.
2. System checks local/remote availability for the selected edition (**Warsh Madani II**):
   - Verified text Edition? **Yes**
   - Matching KFGQPC font? **Yes**
   - Verified Mind Map alignment? **Yes**
   - Matching Warsh recitation audio? **Checked explicitly** — if offline or unavailable, shows a clear message (*"No verified Warsh audio downloaded yet — text & map remain ready; audio will not fall back to Hafs."*).
3. Progress displays clearly tagged per edition, mapping thematic section mastery via `verse_edition_alignment` without confusing verse numbers (`45` vs `46`).

### Journey C — Daily Calm Revision Session (Offline Commute)
1. Opens app offline → **Home** shows *"Offline Mode — Downloaded Surahs ready"*.
2. **Revision Dashboard** groups due items calmly: *Due Today* (section + weak *Rabt* bridge), *Upcoming*, and *Weak Transitions*. No red "OVERDUE!" guilt badges.
3. Completes 2 hidden-text recalls + 1 transition quiz.
4. App updates local FSRS state immediately and queues append-only attempt events in the `expo-sqlite` Outbox.
5. Upon reconnecting later, Outbox silently syncs idempotently to Supabase (if signed in).

### Journey D — Mind Map Creation, Review & Publication (Founder + Scholar in Studio)
1. Selects Surah + Edition(s) in Next.js Content Studio → imports read-only verified KFGQPC text references.
2. Triggers AI Proposal job (Step 2) using approved tafsir grounding → draft created (`ai_analysis_pending`).
3. Deterministic code validators run (hashes, coverage in both Hafs-46 & Warsh-45, offset reassembly, orphan check).
4. Independent cross-model reviewer critiques themes/edges (Step 4) → issues resolved → Adversarial second review compares v1, critique, v2, and validator output (Step 5).
5. Founder inspects Overview, Study preview (mobile frame simulator!), citations, diffs, and AI findings (`awaiting_owner_review`).
6. Approves for **Closed Beta** *(labeled Beta)* OR escalates to **Qualified Scholar** (`awaiting_qualified_review`) for permanent public `published` release.
