# AyahAtlas — Mind Map Engine Specification

> **Phase:** Phase 2 Deliverable (Core IP — Covers Part 20 Doc #13 & Part 8)  
> **Last Updated:** `2026-12-20`

---

## 1. Purpose & Design Philosophy

The Mind Map Engine is the heart of AyahAtlas. It converts **reviewed, structured Surah metadata** linked to **immutable canonical Quran editions** into deterministic, interactive, accessible mobile visual maps—never decorative images and never mutated Quran text.

---

## 2. Structural Hierarchy (Data Model Tree)

```text
Quran Edition (immutable, source-verified)
  └── Surah (e.g., 79: An-Nazi'at)
       └── Mind Map Version (immutable once approved/published; e.g., v1.0.0)
            ├── Main Theme (المحور الرئيسي — 1 to 7 per Surah)
            │    └── Thematic Section (المقطع الموضوعي — study unit for memorization)
            │         └── Subsection / Group (مجموعة آيات — optional finer chunk)
            │              ├── Verse Reference Node (immutable edition-scoped span)
            │              └── Visual Clause Projection (optional non-destructive hub/branch)
            └── Typed Semantic Connections (edges across any node level)
```

### Key Integrity Rules
1. Every canonical verse in the target Surah **must belong to exactly one primary thematic section** (contiguous coverage validator enforces zero gaps and zero accidental duplicate primary assignments).
2. Cross-connections and parallels between sections are modeled as **semantic edges**, never by duplicating primary verse ownership.
3. **Visual Clause Projections (`PD-14`):** Inspired by the founder's Surah An-Naba reference (e.g., `أَلَمْ` branching into 78:6–8, and `لِنُخْرِجَ بِهِ` branching into 78:15–16), a display hub may project a **read-only slice** of an immutable verse using Unicode code-point offsets `(canonical_verse_uid, start_offset, end_offset, display_role)`. A deterministic validator checks that reassembling slices in order matches the canonical verse **byte-for-byte** (minus whitespace normalization rules explicitly disallowed inside Arabic letters/diacritics).

---

## 3. Semantic Relationship Taxonomy (9 Mandatory Types)

Every drawn line or connector **must** carry one explicit semantic type, a concise Arabic label/tooltip, a grounded justification or source citation, and a distinct visual encoding (color + dash/arrow style—never relying on color alone for accessibility!).

| Code | Type (EN / AR) | Meaning | Visual Encoding | Example Use |
| --- | --- | --- | --- | --- |
| `sequential` | Sequential / تتابعي | Direct progression of discourse or recitation | Solid directional arrow (RTL/downward), neutral slate | Opening oaths → scene shift |
| `thematic` | Thematic / موضوعي | Connects sub-ideas to a parent theme | Curved soft solid line, theme hue tint | Supporting proofs → main axis |
| `parallel` | Parallel / متوازٍ | Mirroring structure or repeated rhythmic/grammatical pattern | Double/bracketed soft line, teal accent | Shared stem `أَلَمْ` → 3 creation signs |
| `contrast` | Contrast / تقابل | Opposing groups, fates, or moral states placed side by side | Bidirectional opposed indicator, warm terracotta vs sage | Hellfire vs Paradise (*Two Destinies*) |
| `cause_consequence` | Cause & Consequence / سبب ونتيجة | Action/condition leading directly to result | Solid arrow with small diamond source marker, amber | `لِنُخْرِجَ بِهِ` → grain & gardens |
| `chronological` | Chronological / زمني | Historical sequence of events in a narrative | Numbered stepped solid arrow, ochre | Musa's call → meeting Fir'awn → punishment |
| `question_answer` | Question & Answer / سؤال وجواب | Inquiry paired with divine response or rebuttal | Dashed arrow with `?` → `✓` cue icons, indigo | Asking about the Hour → "to your Lord is its finality" |
| `intro_conclusion` | Intro & Conclusion / مقدمة وخاتمة | Bookending or framing link tying end back to opening | Thin long-arc dotted link (Overview toggleable), gold | Opening certainty of Resurrection → closing Hour |
| `supporting` | Supporting / داعم | Evidence, oath, or example reinforcing a thesis | Subtle dashed line pointing into claim, muted sage | Cosmic creation proof → possibility of Resurrection |

**Hard Rule:** Unlabeled, arbitrary decorative lines are prohibited and rejected by the deterministic validator.

---

## 4. Supported Layout Families (`elkjs` Precomputed Presets)

Layouts are chosen **per Surah or per section** according to the Surah's actual approved structure—never forced into one rigid template.

| Layout ID | Best For | Mobile Strategy | Studio (`elkjs`) Algorithm |
| --- | --- | --- | --- |
| `layered_vertical_rtl` | Narrative progressions, most Makkan Surahs (default Study view) | Natural thumb-scrolling vertical flow, crisp full-width Arabic cards | `layered` (`direction: DOWN`) with RTL sibling ordering |
| `horizontal_sequence_rtl` | Short rhythmic groups or verse-ordering recall | Horizontal RTL carousel / swipeable sequence strip | `layered` (`direction: LEFT`) |
| `two_sided_comparison` | Moral/fate contrasts (*Two Destinies* in An-Nazi'at & An-Naba) | Side-by-side compact columns on tablets/landscape; stacked opposing paired cards on 360 dp phones | `layered` with explicit partition constraints |
| `hierarchical_tree` | Main theme → sections → subsections | Collapsible accordion-tree on Overview; zoomable on canvas | `mrtree` (RTL root) |
| `radial_hub` | Short Surahs anchored around one central axis (e.g., *Al-Ikhlas*, *Al-Fatihah*) | Optional Overview desktop/tablet view; falls back to `hierarchical_tree` on small phones | `radial` |
| `nested_thematic_groups` | Long Medinan Surahs with compound sections & cross-links | Rounded translucent containers grouping related cards | `layered` with `hierarchyHandling: INCLUDE_CHILDREN` |
| `shared_stem_fan` *(Section Sub-layout)* | Rhetorical repetitions (`أَلَمْ`, `لِنُخْرِجَ بِهِ`) | Centered pill hub branching cleanly to 2–3 child cards (scrolls gracefully if > 3) | Custom deterministic fan geometry layered inside ELK box |

**Precomputation Rule:** Heavy `elkjs` layout calculation runs inside the **Next.js Content Studio** (never blocking the mobile UI thread). Versioned coordinates are exported for **3 breakpoints**: `compact_phone` (`360–414 dp`), `large_phone` (`415–599 dp`), and `tablet_desktop` (`600+ dp`).

---

## 5. Dual Map Views + Linear Companion

| View | Purpose | Information Density | Arabic Verse Text |
| --- | --- | --- | --- |
| **1. Overview Mode (`نظرة عامة`)** | Macro structure of the entire Surah (themes, sections, key semantic links, mastery color rings). | Low–Medium (adaptive to `simple` / `standard` / `advanced`). | Short Arabic section titles + verse range badge (e.g., `١–٥`); never microscopic full verses. |
| **2. Study Mode (`وضع الدراسة`)** | Focused deep dive on **one thematic section** at a time. | Comfortable reading & learning density. | Full crisp KFGQPC Uthmani text (`20–26 sp`), optional shared-stem branching, ayah badges, audio controls, hide/recall toggles. |
| **3. Linear View (`عرض متسلسل`)** | Distraction-free sequential reading keeping thematic section dividers and subtle edge colors. | Reading-first Mushaf-inspired flow. | Continuous edition-exact verses; taps sync seamlessly back to the same node in Study/Overview. |

---

## 6. Interaction Contract (Mobile)

| Interaction | Behavior & UX Guardrail |
| --- | --- |
| **Pan & Zoom** | Smooth GPU-accelerated `Skia` canvas (`0.5×` min to `2.2×` max) with pinch, drag, double-tap zoom, and a single **"Reset View"** pill. |
| **Expand / Collapse** | Overview themes toggle smoothly; collapsed nodes show child count + completion ring. |
| **Select Verse / Group** | Opens subtle bottom sheet (*Listen*, *Repeat*, *Hide & Recall*, *Tafsir Note & Citation*, *Verse Connections*). |
| **Path Highlighting** | Tapping a semantic edge or choosing **"Follow Logical Sequence"** illuminates the connected path and gently dims unrelated cards (`opacity: 0.25`). |
| **Show / Hide Text** | Instant 4-state chip: `Full` → `First Words` → `Theme Hint` → `Hidden` (per-card tap-to-peek). |
| **Next Learning Unit** | Persistent contextual footer CTA inside Study Mode (*"Continue to Next Section →"* with a preview of the *Rabt* bridge). |

---

## 7. Mind Map JSON Exchange Schema (Canonical Contract Excerpt)

```json
{
  "schema_version": "1.0.0",
  "surah_number": 79,
  "map_version": "1.0.0-beta.1",
  "status": "awaiting_owner_review",
  "edition_bindings": [
    {
      "edition_id": "kfgqpc-hafs-kufi-v1",
      "verse_count": 46,
      "checksum_sha256": "<verified_at_import>"
    },
    {
      "edition_id": "kfgqpc-warsh-madani2-v1",
      "verse_count": 45,
      "checksum_sha256": "<verified_at_import>"
    }
  ],
  "nodes": [
    {
      "node_id": "sec-79-05-destinies",
      "type": "thematic_section",
      "parent_id": "theme-79-05",
      "order_index": 5,
      "layout_preset": "two_sided_comparison",
      "title_i18n": { "ar": "مصير الفريقين يوم الطامة الكبرى" },
      "color_token": "contrast_axis",
      "icon_key": "balance_scales",
      "complexity_min": "simple",
      "edition_ranges": {
        "kfgqpc-hafs-kufi-v1": { "start_verse": 34, "end_verse": 41 },
        "kfgqpc-warsh-madani2-v1": { "start_verse": 34, "end_verse": 40 }
      },
      "source_citations": [
        { "source_id": "mukhtasar-tafsir", "ref": "79:34-41", "kind": "thematic_summary" }
      ],
      "is_editorial_hypothesis": false
    }
  ],
  "clause_projections": [],
  "edges": [
    {
      "edge_id": "edge-79-contrast-fates",
      "from_node_id": "sub-79-05a-transgressor",
      "to_node_id": "sub-79-05b-godfearing",
      "relationship_type": "contrast",
      "label_i18n": { "ar": "تقابل بين الطغيان والخشية" },
      "citation_required": true,
      "is_editorial_hypothesis": false
    }
  ],
  "precomputed_layouts": {
    "compact_phone": {},
    "large_phone": {},
    "tablet_desktop": {}
  }
}
```
*(Note: Checksums and exact verse text are never typed manually; they are injected exclusively by verified import/build scripts.)*
