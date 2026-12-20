# AyahAtlas — UX/UI Specification & Experience Standards

> **Phase:** Phase 3 Deliverable (Covers Part 20 Doc #17 & Parts 11–14, 23)  
> **Last Updated:** `2026-12-20`

---

## 1. Visual Mood & Experience Principles

AyahAtlas should feel like opening a **quiet, luminous, finely bound modern Mushaf atlas**—never a noisy social app, never a childish cartoon, and never a cold enterprise dashboard.

| Principle | Concrete UX Rule |
| --- | --- |
| **Calm Reverence (*Sakinah*)** | Warm parchment/ivory surfaces in Light Mode and deep midnight-slate (not harsh `#000000`) in Dark Mode. Soft elevation, generous breathing room, zero flashing banners. |
| **Color Means Structure** | Color is **never** decorative filler. Every accent hue represents a Surah thematic axis, semantic relationship, or gentle mastery state—always paired with icons/shapes for color-blind accessibility. |
| **Zero Visual Overwhelm** | Overview shows macro thematic structure; Study shows **one section at a time** at full legible Arabic size. Progressive disclosure keeps controls calm and reachable with one thumb. |
| **RTL-Native Craft** | Every layout, gesture, arrow, tab order, progress bar, sheet handle, and icon mirrors naturally for Arabic (`ar`). Logical properties only (`start`/`end`). |
| **Dignified Encouragement** | Progress feedback uses calm language (*«بدأت تُتقن هذا المقطع»*, *«راجعناه اليوم»*). Zero red "STREAK LOST!", zero guilt timers, zero spiritual ranking or leaderboards. |
| **Honest States** | Every single screen defines: `Loading` (calm skeleton), `Empty` (helpful guidance), `Offline` (reassuring banner showing downloaded access), `Error` (plain Arabic recovery CTA), and `Unavailable Riwaya Resource` (explicit, zero silent fallback). |

---

## 2. Complete Screen Inventory (19 Mobile Screens + Desktop Studio)

### 2.1 Mobile App Screens (iOS & Android)

| # | Screen | Navigation Entry | Primary Job | Required States |
| --- | --- | --- | --- | --- |
| `M-01` | **Splash & Brand Intro** | App launch | Load fonts, SQLite, active edition, theme cleanly in < 2.5 s. | Init, Recovery fallback |
| `M-02` | **Onboarding (4 Compact Cards)** | First launch | Intro visual method → Choose Riwaya (Hafs/Warsh) → Optional goal/level/time → Enter as Guest. | Skip visible on steps 1–3; never forces account |
| `M-03` | **Auth (Optional Sign-In / Sign-Up)** | Settings / Optional banner | Adult email/password or magic link for cloud sync; reset password. | Guest bypass, Validation error, Offline notice |
| `M-04` | **Home Dashboard (`الرئيسية`)** | Tab 1 (Rightmost) | Continue last section, Today's Revision summary card, Pilot Surah spotlight, gentle status bar. | First-time empty, Active learner, Offline |
| `M-05` | **Surah Library (`السور`)** | Tab 2 | Browse Pilot/Beta & upcoming Surahs; filter (`All`, `Downloaded`, `In Progress`); edition badge. | Populated, Empty filter, Offline |
| `M-06` | **Search** | Library header | Fast offline Arabic search across Surah names, thematic titles, and verses (active edition only). | Idle hints, Live results, No matches |
| `M-07` | **Surah Detail** | Tap Surah card | Surah metadata (Meccan/Medinan, active riwaya verse count `46`/`45`), Beta/Scholar badge, thematic summary, download pack button, *"Start Overview"* & *"Linear Read"* CTAs. | Not downloaded, Downloading %, Ready, Audio unavailable |
| `M-08` | **Mind Map Overview (`نظرة عامة`)** | Surah Detail / Study back | Macro interactive Surah structure on GPU Skia canvas; theme expand/collapse; semantic links; path highlight; Reset View pill; complexity toggle. | Loading layout, Normal, Path Highlighted, Offline |
| `M-09` | **Mind Map Study (`وضع الدراسة`)** | Tap Overview section | Focused single-section map with crisp KFGQPC verses, optional `shared_stem_fan` hubs, *Rabt* bridge indicator, quick Hide toggle, Listen CTA, and *"Next Section"* bar. | Full text, First-word hint, Hidden, Playing, Offline |
| `M-10` | **Linear Reading View (`عرض متسلسل`)** | Mode toggle in Overview/Study | Clean sequential Mushaf-inspired view with thematic dividers and subtle colored left/right margin rail. | Full, Hidden (for recall), Playing |
| `M-11` | **Verse Interaction Bottom Sheet** | Tap any verse/card | Play from verse, Loop verse, Hide/Peek, Copy verse *(with edition credit)*, View Tafsir citation note, View connected edges. | Loaded, No citation fallback, Copy confirmed |
| `M-12` | **Memorization Session (`جلسة حفظ`)** | Study CTA / My Hifz | Calm 5-step guided flow: Understand → Listen → Repeat → Connect (*Rabt*) → Test Recall. | Step progress, Pause/Resume, Calm finish |
| `M-13` | **Audio Player (Mini Bar + Full Sheet)** | Persistent dock when active | Edition/reciter badge, verse progress, A–B range repeat, repeat count (`1/3/5/10/∞`), speed (`0.75×–1.5×`), background/lock-screen controls. | Loading, Playing, Paused, Offline error, No matching riwaya audio |
| `M-14` | **Active Recall Exercises** | Memorization / Recall tab | 3 calm modes: Progressive Hide, Cloze (missing word), Next-Verse / *Rabt* Transition. Separate objective accuracy + calm self-assessment (*Again/Hard/Good/Easy*). | Active prompt, Peek used, Revealed, Summary |
| `M-15` | **My Memorization (`حفظي`)** | Tab 3 | Active Surahs, 6-state mastery distribution (self-assessed vs repeatedly tested clearly split!), weak *Rabt* bridges list. | Empty (first visit), Active |
| `M-16` | **Revision Dashboard (`المراجعة`)** | Tab 4 | Today's calm plan (respects daily time cap), 7-day forecast bar, Weak sections, History. | Nothing due today (*rest day!*), Items due, Offline |
| `M-17` | **Progress & Retention Details** | My Hifz / Revision | Per-section timeline, accuracy trends, honest retention disclaimer (*"Self-review complements a qualified teacher"*). | Sparse data, Rich history |
| `M-18` | **Settings, Downloads & Attribution** | Tab 5 (`المزيد`) | Riwaya switcher, Complexity (`simple`/`standard`/`advanced`), Theme, Font size, Download Manager (pack size/delete), Account/Sync/Export/Delete, **Parental Gate**, Sources & Licenses, Feedback. | Guest, Signed-in, Syncing, Offline |
| `M-19` | **Help, Feedback & Error Reporting** | Settings | Short visual guide, report a typo/alignment issue (attaches `edition_id` + `map_version`), contact/privacy policy. | Form idle, Queued offline, Submitted |

### 2.2 Internal Desktop Web Studio (`apps/admin` — Next.js)
1. **Studio Login & Role Gate** (MFA-ready, least privilege).
2. **Content Queue Dashboard** (drafts by lifecycle status, validator alerts, pending reviews).
3. **Canonical Editions & Source Registry** (strictly read-only text inspector, checksums, license flags, audio boundary audit logs).
4. **Mind Map Studio Workspace** (3-pane desktop layout: RTL Hierarchy Tree | Interactive `elkjs` Canvas + **Mobile Frame Preview Simulator** | Node/Edge/Clause-Offset/Citation Inspector).
5. **AI Pipeline & Review Console** (trigger runs, view Step 3 validator report, Step 4 critique, Step 5 adversarial diff, token/model audit trail).
6. **Version Diff, Approval & Publication Log** (`Beta Approve`, `Submit to Scholar`, `Scholar Sign-Off`, `Archive`, immutable audit log).

---

## 3. Core Memorization & Recall Micro-Interactions

- **One-Tap Calm Hide Cycling:** Single segmented pill at top of Study Mode cycles smoothly between:
  `ظاهر` (Full) → `بدايات` (First Words) → `معنى` (Theme Hint only) → `مخفي` (Hidden) — with haptic feedback (`Light`).
- **Tap-to-Peek Without Shame:** Tapping a hidden verse gently cross-fades the Arabic text into view (`200 ms`) and records a subtle peek counter—no harsh buzzer, no red X flash.
- ***Rabt* Bridge Cards:** At the bottom of every Study section, a slim connector card previews the **next section's theme + semantic relationship** (e.g., *«سبب ونتيجة ← ننتقل من أدلة الخلق إلى يوم الطامة»*) so transitions become effortless mental hooks.
- **Audio Range Loop Setup:** Inside the expanded Audio Sheet, tapping `تكرار مقطع` lets the user select exact `From → To` verses within the active edition and repeat `×3 / ×5 / ×10 / ∞` without leaving the Study screen.

---

## 4. Accessibility & Multi-Device Ergonomics

| Requirement | Standard |
| --- | --- |
| **Small Phone Support** | Tested down to **360 × 640 dp** (zero horizontal overflow; `two_sided_comparison` stacks cleanly into opposing paired cards below `420 dp`). |
| **Tablet / Large Screen** | Centered max reading width (`680 dp` linear text); Overview expands to spacious multi-column layout; `two_sided_comparison` renders true side-by-side opposing columns. |
| **Touch Targets** | Minimum `44 dp` (`advanced`), `48 dp` (`standard`), `52 dp` (`simple` / children). |
| **Screen Readers** | Arabic `accessibilityLabel` + `accessibilityHint` for every node, semantic edge (*"علاقة تقابل بين..."*), verse badge, and audio control. |
| **Color Blindness** | Every thematic edge uses **distinct dash/arrow geometry + icon**, and mastery badges pair **icons + text labels** with color. |
| **Motion Sensitivity** | Honors OS `Reduce Motion` (instant cross-fades replace zoom springs). |
