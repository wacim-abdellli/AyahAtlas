# AyahAtlas — Pilot #1 & Visual Grammar Benchmark #2 Blueprint

> **Phase:** Phase 2 Deliverable (`CD-10`)  
> **Status:** `DRAFT ARCHITECTURAL BLUEPRINT — Pending Official KFGQPC Import & Full 8-Step Review Pipeline`  
> **Warning:** This blueprint documents structural layout, multi-riwaya alignment design, and visual grammar validation. It is **NOT** approved production Quran content and intentionally avoids embedding unimported verbatim Quran verse strings.

---

## 1. Pilot #1 — Surah An-Nazi'at (Surah 79 | سورة النازعات)

### 1.1 Why Pilot #1 Tests the Entire Platform
- **Makkan Surah** centered on **affirming Resurrection & Reckoning, awakening heedless hearts, and warning of the Hour**.
- **True Multi-Riwaya Stress Test:** **46 verses** in Hafs 'an Asim (Kufi) vs **45 verses** in Warsh 'an Nafi' (Madani II).
- **Rich Relationship Diversity:** Exercises 6 distinct semantic relationship types (`sequential`, `supporting`, `chronological`, `contrast`, `question_answer`, `intro_conclusion`) plus `two_sided_comparison` layout.

### 1.2 Proposed 5-Arc Thematic Structure (Grounded in Classical & Contemporary Tafsir)

*Primary Reference Candidates:* *Al-Tahrir wa al-Tanwir* (Ibn Ashur), *Al-Mukhtasar fi al-Tafsir*, *Tafsir al-Sa'di*, *Tafsir Ibn Kathir* (citation verification required in Step 1).

| Arc / Section ID | Arabic Working Title | English Working Title | Hafs (Kufi) Range | Warsh (Madani II) Range* | Layout Preset | Outgoing Semantic Edge | Color Token |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `arc-79-01` | القسم بأحوال الملائكة لتأكيد البعث | Oaths by the Angels Affirming Resurrection | `1–5` | `1–5` *(verify on import)* | `layered_vertical_rtl` | `sequential` → `arc-79-02` | `theme_slate_teal` |
| `arc-79-02` | أهوال يوم القيامة وإنكار المكذبين | Terrors of Resurrection & Deniers' Objection | `6–14` | `6–14` *(verify on import)* | `layered_vertical_rtl` + `question_answer` sub-link | `supporting` (historical warning) → `arc-79-03` | `theme_indigo` |
| `arc-79-03` | قصة موسى وفرعون عبرةً لمن يخشى | Story of Musa & Fir'awn (Warning Against Tyranny) | `15–26` | `15–26` *(verify on import)* | `layered_vertical_rtl` (`chronological` steps) | `thematic` (pivot to cosmic proof) → `arc-79-04` | `theme_amber_ochre` |
| `arc-79-04` | دلائل القدرة الإلهية في خلق الكون | Cosmic Proofs of Allah's Power to Recreate | `27–33` | `27–33` *(verify on import)* | `layered_vertical_rtl` + `supporting` links | `cause_consequence` (Reckoning arrives) → `arc-79-05` | `theme_emerald_earth` |
| `arc-79-05a` | مصير الطاغين: الجحيم | Fate of the Transgressor (*Hellfire*) | `34–39` | `34–38` *(merged boundary — verify)* | **`two_sided_comparison` (Side A)** | **`contrast`** ↔ `arc-79-05b` | `theme_terracotta` |
| `arc-79-05b` | مصير من خاف مقام ربه: الجنة | Fate of the God-Fearing (*Paradise*) | `40–41` | `39–40` *(verify on import)* | **`two_sided_comparison` (Side B)** | `sequential` → `arc-79-06` | `theme_sage_garden` |
| `arc-79-06` | حقيقة وقت الساعة والإنذار الأخير | Closing Q&A on the Timing of the Hour | `42–46` | `41–45` *(verify on import)* | `layered_vertical_rtl` (`question_answer`) | `intro_conclusion` ⇢ `arc-79-01` | `theme_deep_gold` |

*\*Note: Exact Warsh Madani II verse ranges above reflect the documented Kufi vs Madani II count difference (46 vs 45, centered on the verse-ending divergence at `فأما من طغى` and `ولأنعامكم`). **Every boundary MUST be verified programmatically against the imported KFGQPC Warsh dataset** during Step 1—never hardcoded by assumption.*

### 1.3 Visual Study Affordances in Pilot #1
- **Overview Mode:** Displays 5 main thematic nodes (with Arc 5 branching neatly into two side-by-side opposing pills: *Transgressor* vs *God-Fearing*), connected by clean typed RTL arrows and one toggleable dotted `intro_conclusion` arc linking Closing back to Opening.
- **Child / `simple` Mode:** Collapses `arc-79-03` (Musa & Fir'awn) into 3 gentle chronological mini-cards (*The Call* → *The Denial & Signs* → *The Lesson*) so young learners absorb 3–4 verses at a time.
- **Active Recall Highlight:** The boundary between `arc-79-02` → `arc-79-03` (transition from Resurrection objection to Musa's story) and `arc-79-04` → `arc-79-05` (*Al-Tammah al-Kubra*) are prioritized as high-value **`Rabt` Transition Recall** exercises.

---

## 2. Visual Grammar Benchmark #2 — Surah An-Naba (Surah 78 | سورة النبأ)

### 2.1 Why Benchmark #2 Validates Our Visual Language
- Matches the founder's uploaded visual reference image (`media_1797801089317_887a6b38.jpg`, depicting verses 1–20).
- **Verse Count:** **40 verses** in **both** Hafs 'an Asim (Kufi) and Warsh 'an Nafi' (Madani II) — *(only Basran counts 41)* — simplifying comparison while allowing us to focus deeply on **visual clause branching (`PD-14`)**.

### 2.2 Mapping the Reference Image Into Our Safe Engine Architecture

| Reference Element (`78:1–20`) | AyahAtlas Engine Representation | Integrity Check |
| --- | --- | --- |
| **Title Header + Top-Right RTL Flow** | Surah header node + `layered_vertical_rtl` preset | Automatic RTL layout via `elkjs` |
| **Verses `1–5` (Questioning & Warning)** | Cool teal/slate cards; `?` icon on `1–2`, gentle `✓` emphasis cue on `4–5` | Icon tokens only (`icon_key`); zero inline emoji clutter |
| **Shared Hub `أَلَمْ` (`78:6–8`)** | **`shared_stem_fan` projection** — pill hub displays canonical prefix slice of `78:6`, fanning horizontally into 3 parallel cards (`6`, `7`, `8`) | Validator `V-07` confirms full canonical text of `78:6` is preserved intact; tapping plays full `78:6` |
| **Paired Alternating Verses (`9–13`)** | Grouped *Human Rest / Day-Night / Seven Heavens & Sun* with subtle minimal icons (moon/night, sun) | Icons optional & off in `advanced` mode |
| **Shared Hub `لِنُخْرِجَ بِهِ` (`78:14–16`)** | `cause_consequence` edge from `14` (rain) → hub node referencing canonical prefix slice of `78:15` → 2–3 output cards covering rest of `15` and `16` | Validator `V-07` confirms exact Unicode reassembly of `78:15` & `78:16` with zero missing harakat |
| **Verses `17–20` (Day of Decision)** | Color shift from warm amber/gold (Creation) back to cool blue/indigo (Judgment) marking structural transition | Semantic color shift reinforces thematic boundary memorization |
| **Verses `21–40` (Remaining Slides 2/3 & 3/3)** | Extend cleanly with `two_sided_comparison`: *Jahannam for Transgressors (`21–30`)* vs *Triumph for the Righteous (`31–36`)* → *Closing Majesty & Warning (`37–40`)* | Full Surah coverage validated (`V-03`: 40/40) |

### 2.3 Benchmark #2 Mobile Improvement Over the Static Poster
On a 360 dp wide phone:
- The static poster squeezes 20 verses + huge side whitespace + decorative clip-art onto one cluttered screen.
- AyahAtlas splits it cleanly into **1 crisp Overview screen** (4 macro blocks: *Questioning*, *Cosmic Proofs*, *Judgment & Two Fates*, *Closing*) and **4 spacious Study screens** where every KFGQPC Arabic verse renders comfortably at `22–26 sp`, with synchronized audio playback, tap-to-hide recall, and `shared_stem_fan` hubs that never crush text width.
