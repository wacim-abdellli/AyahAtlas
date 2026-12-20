# AyahAtlas — Design System (`أطلس الآيات`)

> **Phase:** Phase 3 Deliverable (Covers Part 20 Doc #18 & Part 14.1)  
> **Last Updated:** `2026-12-20`  
> **Design Tokens Target:** Shared TypeScript token package (`packages/design-system`) consumed identically by React Native (Mobile) and Tailwind/CSS variables (Next.js Content Studio).

---

## 1. Brand Identity & Logo Direction

- **Arabic Wordmark:** **أطلس الآيات** (refined modern Naskh/Kufic-inspired geometric feel, dignified and serene).
- **Latin Wordmark:** **AyahAtlas** (clean humanist sans, balanced weight).
- **Logo Mark Concepts (Vector, Monochrome-Safe):**
  1. **Compass-Star + Connected Arcs** *(Primary Recommended)*: An understated 8-point Islamic geometric star subtly fused with 3 curving atlas route arcs — symbolizing *guidance + thematic navigation + connected memorization*.
  2. **Open Mushaf Folded into Map Contours**: Minimal open book spine with two soft topographic elevation curves.
- **Avoid:** Literal cartoonish magnifying glasses, glowing neon AI brains, generic stock mosques, or busy intricate filigree that turns muddy at 24 px.

---

## 2. Color System (Light & Dark Themes — WCAG AA Verified)

### 2.1 Core Brand & Neutral Surfaces

| Token | Light Mode (*Warm Parchment Atlas*) | Dark Mode (*Midnight Ink*) | Usage |
| --- | --- | --- | --- |
| `bg.canvas` | `#F9F6F0` | `#0F1419` | Primary app & map background (easy on eyes for long Hifz) |
| `bg.surface` | `#FFFFFF` | `#161E26` | Cards, verse containers, bottom sheets |
| `bg.elevated` | `#F2ECE1` | `#1E2832` | Subtle chips, grouped toolbars, linear section headers |
| `border.subtle` | `#E4DDD0` | `#2A3642` | Hairline dividers, resting node borders |
| `text.primary` | `#1A2421` | `#F0ECE3` | Quran text & primary headings (`> 14:1` contrast) |
| `text.secondary` | `#4E5B56` | `#A9B4B0` | UI labels, hints, subtitles (`≥ 6.5:1` contrast) |
| `text.muted` | `#6E7A75` | `#7E8B86` | Timestamps, secondary metadata (`≥ 4.5:1` contrast) |
| `brand.primary` | `#1B5E4B` *(Deep Atlas Emerald)* | `#4CA98C` | Primary CTAs, active tabs, selected focus rings |
| `brand.accent` | `#B88A3B` *(Refined Brass Gold)* | `#D9AE5F` | Ayah-number rosettes, active verse indicator, gentle milestones |

### 2.2 Semantic Thematic Axis Palette (Mind Map Structure)

Inspired by the clear warm-vs-cool separation in the founder's Surah An-Naba reference—elevated into a cohesive, calm, high-contrast palette:

| Token | Light Fill / Stroke / Text | Dark Fill / Stroke / Text | Thematic Meaning Examples |
| --- | --- | --- | --- |
| `theme_slate_teal` | `#EAF3F5` / `#2C6E7E` / `#16424D` | `#14272C` / `#5CA9BC` / `#D6EEF4` | Questioning, oaths, opening statements |
| `theme_indigo` | `#EEF0F8` / `#475890` / `#253058` | `#1B2034` / `#8394CF` / `#DFE5FA` | Day of Judgment, unseen realities, Q&A |
| `theme_amber_ochre` | `#FDF5E6` / `#B67B1E` / `#66410A` | `#2C2212` / `#DFAC52` / `#FBEBC9` | Prophetic narratives, cosmic proofs (Creation, sun, rain) |
| `theme_emerald_earth` | `#EAF4EF` / `#2D7358` / `#164231` | `#142820` / `#60B491` / `#D7F0E5` | Earth, provisions, growth, divine mercy |
| `theme_sage_garden` | `#E8F5E9` / `#3B7A47` / `#1D4424` | `#15291A` / `#6DB87B` / `#DAF2DE` | Paradise, righteous destination, reassurance |
| `theme_terracotta` | `#FBECE8` / `#A84A38` / `#622418` | `#2E1A16` / `#DC7A66` / `#FADAD3` | Hellfire, transgression, solemn warning *(calm, never neon red)* |
| `theme_deep_gold` | `#FBF5E4` / `#9A7421` / `#553D0A` | `#292211` / `#CEAA52` / `#F7EBC8` | Majesty, concluding reminder, framing bookend |

### 2.3 Gentle Mastery & Feedback States

| State | Color Cue | Icon Pair | Copy Rule |
| --- | --- | --- | --- |
| `not_started` | Neutral `border.subtle` | Hollow circle | «لم يبدأ بعد» |
| `learning` | Soft `theme_amber_ochre` | Half ring | «قيد الحفظ» |
| `memorized_self` | Soft `theme_slate_teal` | Check outline | «محفوظ (تقييم ذاتي)» |
| `needs_revision` | Soft `brand.accent` (gold, **never panic red**) | Refresh arrow | «يحتاج مراجعة قريبة» |
| `recently_revised` | Soft `theme_emerald_earth` | Check filled | «رُوجِع حديثًا» |
| `strongly_retained` | Solid `brand.primary` ring | Shield / Star check | «راسخ بأداء متكرر» |

---

## 3. Typography & Arabic Font Pairing

| Role | Font Family | Weights / Sizes | Line Height | Notes |
| --- | --- | --- | --- | --- |
| **Canonical Quran Text (Hafs)** | **KFGQPC Uthmanic Hafs** *(exact unaltered)* | `22 sp` default (`18–32 sp` user scale) | `1.95× – 2.15×` | Generous line height **prevents clipping of stacked harakat & waqf marks**! |
| **Canonical Quran Text (Warsh)** | **KFGQPC Uthmanic Warsh** *(exact unaltered)* | `22 sp` default (`18–32 sp` user scale) | `2.0× – 2.2×` | Loaded strictly when `edition_id` is Warsh (`CD-05`). |
| **Arabic UI Font** | **IBM Plex Sans Arabic** *(or Readex Pro / Tajawal — validate in Spike 0)* | Regular `400`, Medium `500`, SemiBold `600`, Bold `700` | `1.45× – 1.55×` | Clean geometric legibility, crisp numerals, pairs cleanly with English/French future locales. |
| **Latin UI Font (EN/FR Ready)** | **IBM Plex Sans** (or Inter) | `400 / 500 / 600 / 700` | `1.4×` | Matches Arabic x-height seamlessly for mixed brand/version text. |

### Type Scale (UI Tokens)
- `display.surah`: `28 sp` Bold (Surah headers)
- `title.screen`: `20 sp` SemiBold (Screen headers)
- `title.section`: `17 sp` SemiBold (Mind map section titles)
- `body.md`: `15 sp` Regular (Primary UI body)
- `body.sm`: `13 sp` Regular (Citations, metadata)
- `label.chip`: `12 sp` Medium (Badges, relationship labels — never below `12 sp`!)
- `quran.study`: `22 sp`–`26 sp` Regular (Readable Study & Linear views)
- `quran.node_compact`: `17 sp`–`19 sp` (Compact clause hubs only — never smaller!)

---

## 4. Spacing, Radii, Elevation & Motion

- **Base Grid:** `4 dp` (`4, 8, 12, 16, 20, 24, 32, 48 dp`). Screen horizontal padding: `16 dp` (compact phones), `24 dp` (tablets).
- **Corner Radii:** `sm: 8 dp` (chips, badges), `md: 12 dp` (inputs, compact pills), `lg: 16 dp` (verse cards, section nodes), `xl: 24 dp` (bottom sheets, hero cards), `full: 999 dp` (ayah rosettes, buttons, stem hubs).
- **Elevation (Soft, Flat-First):** Minimal shadows (`elevation: 1–2` light mode); crisp `1 dp` tonal borders in Dark Mode (never harsh glowing box-shadows).
- **Motion:** Calm, natural springs (`damping: 20, stiffness: 180`), `180–240 ms` cross-fades for hiding/peeking verses, `300 ms` focus pan transitions. Strictly disabled when OS `Reduce Motion` is enabled.

---

## 5. Core Component Library (`packages/design-system`)

| Component | Key Anatomy & States |
| --- | --- |
| **Ayah Rosette Badge** | Octagonal/circular brass-gold vector ring displaying edition-exact verse number (`Eastern` or `Western` numerals configurable; defaults to Arabic-Indic `١ ٢ ٣` in Arabic UI). |
| **Mind Map Section Node (Overview)** | Theme tint fill, `2 dp` colored leading-edge accent strip, concise Arabic title, verse range chip (`١–٥`), subtle mastery progress arc, collapse chevron (`▾`). |
| **Verse Study Card** | Clean `bg.surface` card, ayah rosette top-start, crisp KFGQPC text, optional subtle thematic icon, tap-to-peek mask overlay, quiet play icon button. |
| **Shared-Stem Hub Pill (`PD-14`)** | Centered rounded capsule (`bg.elevated` + `brand.accent` ring) displaying canonical clause slice (`أَلَمْ`, `لِنُخْرِجَ بِهِ`) with smooth Bezier SVG/Skia branch curves fanning to child cards. |
| **Semantic Edge Label** | Small rounded pill centered on edge curve showing 1–2 word Arabic relation + micro icon (e.g., `تقابل`, `سبب ونتيجة`, `سؤال وجواب`). |
| **Riwaya / Edition Badge** | Always-visible calm chip: e.g., `حفص • الكوفي` or `ورش • المدني الأخير`. Clicking opens switcher info. |
| **Review Status Pill** | Honest pill: `نسخة تجريبية` (*Beta*) vs `معتمد علميًا` (*Scholar-Certified*). |
| **Docked Mini Audio Bar** | Floating pill above tab bar: active Surah/verse range, play/pause, repeat badge (`×3`), close button, slim progress hairline. |
| **Calm Button Set** | `Primary` (solid emerald), `Secondary` (soft surface + emerald border), `Ghost` (text-only), `Destructive` (muted terracotta, confirmation required for delete). |
| **Skeleton / Empty / Error Blocks** | Reusable branded states with soft calm illustrations (geometric compass/scroll line art, monochrome-safe). |
