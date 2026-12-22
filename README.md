<div align="center">

<img src="web/icons/Icon-192.png" alt="Mathani (مَثاني) Logo" width="112" height="112" />

# مَثاني — Mathani

> **«كِتَٰبٗا مُّتَشَٰبِهٗا مَّثَانِيَ»** — سورة الزمر (39:23)

**An offline-first, Arabic-first RTL Flutter app for visual Quran memorization, structural understanding, and calm spaced revision.**

![Flutter](https://img.shields.io/badge/Flutter-3.38.7-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.10.7-0175C2?logo=dart&logoColor=white)
![Surahs](https://img.shields.io/badge/Surahs-114%20Complete-6B3E26)
![Riwayat](https://img.shields.io/badge/Riwayat-Hafs%20%E2%80%A2%20Warsh%20%E2%80%A2%20Qalun-B58430)
![Reciters](https://img.shields.io/badge/Timed%20Reciters-73%20Verified-4A6B53)
![Ads](https://img.shields.io/badge/Ads%20%26%20Tracking-Zero-2E7D32)

</div>

---

## Overview

**Mathani (مَثاني)** transforms every Surah of the Holy Quran into an **interactive, branching mind-map tree** so learners can grasp the architecture, rhetorical flow, and thematic connections of the verses — not just memorize isolated lines.

Built around a calm **Kairouan Manuscript** light theme and a **Royal Obsidian Gold** dark theme, the app combines canonical KFGQPC typography, multi-riwaya precision, continuous synchronized audio, authentic Tafsir, adaptive quizzing, and automatic local revision scheduling — with **zero ads, zero tracking, and zero silent riwaya fallbacks**.

---

## Key Features

### 1. All 114 Surahs as Interactive V12 Mind-Map Trees
- **Complete Quran coverage** across **3 study modes** (`tree`, `canvas`, `overview`).
- **343 multi-card split long ayahs** (`1,176` clause cards) with dual-riwaya clause boundaries (`clauses` + `warshClauses`) that pass **byte-exact reassembly**.
- **4-type color-coded connector pills** (`حكم` rule, `عبرة` insight, `ربط` link, `آية` sign) with tap insights and inter-clause stem links.
- **100 Quranic motif cues**, live bookmark badges directly on saved verses, and searchable quick jumps.

### 2. Three Canonical Riwayat (Zero Silent Fallback)
| Riwaya | Counting System | Canonical Verses | KFGQPC Font | Timed Reciters |
| :--- | :--- | :---: | :--- | :---: |
| **Hafs 'an 'Asim** (حفص) | Kufi | `6,236` | `hafs.18.ttf` | `47` |
| **Warsh 'an Nafi'** (ورش) | Madani II | `6,214` | `warsh.10.ttf` | `14` |
| **Qalun 'an Nafi'** (قالون) | Madani II | `6,214` | `qaloon.10.ttf` | `12` |
| **Total** | | **`18,664`** | | **`73`** |

> If text, numbering, font, timing, or audio is unavailable for the selected riwaya, Mathani **never** silently substitutes another riwaya.

### 3. Synchronized Audio & Full 114-Surah Offline Downloads
- **73 live-verified continuous full-Surah reciters** backed by `mp3quran.net` + millisecond `ayat_timing` (including explicit `ayah == 0` Basmalah handling to prevent off-by-one shifts).
- **Offline Downloads Manager** in Settings and **1-tap download / stop buttons** on every Surah row with live offline pin status.
- Fast offline DNS guard: skips opening an empty player when uncached & offline while launching immediately for locally cached Surahs.
- Inline searchable reciter switcher inside Guided Hifz Step 2 (`استمع`), RTL progress bar with LTR timestamps, and RTL transport controls.

### 4. Authentic Tafsir & Mutashabihat
- **8 classical & contemporary Tafsir sources** cached locally on demand (`الميسّر`, `المختصر`, `السعدي`, `ابن كثير`, `الطبري`, `القرطبي`, `الجلالين`, `الغريب`).
- Automatic boundary alignment across **59 divergent Surahs** between Hafs (Kufi) and Warsh/Qalun (Madani II) via `assets/trees/riwaya_alignment.json`.
- **Hafs-only Mutashabihat lookup** (Qari Idrees Al Asim, `CC0 1.0`) — intentionally omitted on Warsh/Qalun to prevent shifted ayah numbers.

### 5. Calm Spaced Revision & Smart Notifications
- Local adaptive spaced-repetition scheduling with exact calendar due dates, 7-day forecast ribbon, and honest self-rating inside the Guided Hifz flow.
- **Opt-in OS-level reminders** (`reviewRemindersEnabled = false` by default — never forces a system permission dialog on launch) powered by `flutter_local_notifications`, `timezone`, and an Android `BOOT_COMPLETED` receiver.
- **Automatic optimal quiet windows** (no manual time picker required):
  - **07:15** — Rotating daily sacred-knowledge (`العلم الشرعي`) and gentle start motivation (even before memorizing a single branch).
  - **19:30** — Per-Surah due review reminders staggered 15 minutes apart with the Surah name and a real canonical short verse from SQLite.
  - **20:30** — Calm evening nudge to begin when no review cards exist yet.
- Quiet, silent, low-priority welcome notification shown once on first app entry.

### 6. Home Dashboard, Quiz Academy & Transparency
- **Focused Home Dashboard:** Hero resume folio, real SQLite recent Surahs shelf, Quiz Academy showcase (6 modes × 3 difficulties + missed-verse bank), live **ملخّص رحلتك** snapshot (memorized branches, due today, offline Surahs), and smart **سور تستحق اهتمامك** shelf.
- **Dedicated Verifiable Sources & Licenses Sheet** in Settings with one-tap URL copying and Flutter's full open-source `showLicensePage`.
- **Illuminated Az-Zumar `39:23` Naming Plaque** at the bottom of Settings in exact canonical `KFGQPCHafs` script.
- **Heirloom Kairouan Mihrab & Calligraphic Tree Emblem** rendered identically across the Flutter animated splash/masthead and all **44** Android, iOS, and Web icon assets.

---

## Integrity & Privacy Rules

| Rule | Commitment |
| :--- | :--- |
| **CD-01: Quranic Integrity** | Canonical KFGQPC text is never hardcoded, mutated, or LLM-generated. Every split/clause passes byte-exact reassembly. |
| **CD-02: Zero Silent Fallback** | No silent substitution across Hafs, Warsh, or Qalun for text, font, numbering, timing, or audio. |
| **CD-03: Git & License Safety** | Raw licensed assets (`/assets/data/`, `/assets/fonts/`, `*.db`, `*.mp3`, `*.apk`, `.env`) remain strictly gitignored. |
| **Privacy** | 100% offline-first canonical database, zero ads, zero analytics, zero tracking SDKs, zero accounts required. |

---

## Data Sources & Attribution

Every source below is also surfaced inside the app under **المزيد → المصادر والتراخيص الرسمية**:

| Domain | Source | License / Notes |
| :--- | :--- | :--- |
| Canonical text & fonts | [King Fahd Glorious Quran Printing Complex (KFGQPC)](https://qurancomplex.gov.sa/) | Official Hafs, Warsh & Qalun editions |
| Secondary Hafs check | [Tanzil Project](https://tanzil.net/) | `CC BY 3.0` |
| Audio & Ayah timing | [MP3Quran](https://mp3quran.net/) (`api/v3/ayat_timing`) | 73 live-verified continuous reciters |
| Arabic Tafsir (8 sources) | [spa5k/tafsir_api](https://github.com/spa5k/tafsir_api) | Cached locally on demand; 59-Surah aligned |
| Mutashabihat (Hafs only) | [Waqar144/Quran_Mutashabihat_Data](https://github.com/Waqar144/Quran_Mutashabihat_Data) | `CC0 1.0` (Qari Idrees Al Asim) |
| Arabic UI Typography | IBM Plex Sans Arabic | `SIL OFL 1.1` |

---

## Getting Started

### Prerequisites
- **Flutter** `3.38.x` / **Dart** `3.10.x`
- **Python 3** (optional — only needed to run tree validators or regenerate brand icons)
- Licensed canonical DB (`assets/data/quran_canonical_v3.db`) and KFGQPC fonts (`assets/fonts/*.ttf`) placed in the gitignored `assets/` directories

### Common Commands

```bash
# 1. Install Dart dependencies
flutter pub get

# 2. Sync & SHA-256 verify KFGQPC assets (when bootstrapping a fresh clone)
dart run tool/sync_quran_assets.dart

# 3. Validate all 114 V12 tree packs
python tool/validate_tree_packs.py

# 4. Regenerate all 44 Kairouan Mihrab & Tree icons (Android, iOS, Web)
python tool/generate_brand_icons.py

# 5. Static analysis & full test suite (canonical hashes, trees, recall, audio guards)
flutter analyze
flutter test

# 6. Run live on a connected device
flutter run

# 7. Build arm64 release APK
flutter build apk --release --target-platform android-arm64
```

> **Windows PowerShell 5.1:** Chain commands with `;` (instead of `&&`) and prepend your Flutter `bin/` directory to `$env:PATH` if needed.

> **Google Play Publishing Note:** Before uploading to Google Play Console, replace the `debug` signing config in `android/app/build.gradle.kts` with your private upload keystore (`.jks` + `key.properties`, strictly gitignored) and build a signed bundle with `flutter build appbundle --release`.

---

## Repository Structure

```text
Mathani/
├── lib/
│   ├── main.dart                                  # RTL MaterialApp shell & 5-tab navigation
│   ├── data/
│   │   ├── surah_trees.dart                       # Core tree metadata & pack bridge
│   │   ├── verse_explanations.dart                # Built-in explanation hooks
│   │   └── services/
│   │       ├── canonical_asset_service.dart       # Read-only SQLite canonical reader (18,664 verses)
│   │       ├── audio_playback_service.dart        # Continuous Surah MP3 player (no silent fallback)
│   │       ├── audio_cache_service.dart           # Offline Surah MP3 download & cache manager
│   │       ├── ayat_timing_service.dart           # Millisecond timing parser (Basmalah ayah==0 safe)
│   │       ├── tafsir_service.dart                # 8-source Tafsir client with 59-Surah alignment
│   │       ├── mutashabihat_service.dart          # Hafs-only CC0 Mutashabihat lookup
│   │       ├── review_notification_service.dart   # Optimal-window OS alarms & Ilm motivation
│   │       ├── tree_pack_service.dart             # Modular 114-Surah V12 tree loader
│   │       ├── explanation_pack_service.dart      # Contextual verse explanation loader
│   │       └── local_storage_service.dart         # Local progress, bookmarks & settings SQLite store
│   ├── domain/
│   │   ├── models/quran_models.dart               # Immutable Quran, riwaya, Tafsir & connector models
│   │   └── use_cases/
│   │       ├── fsrs_and_recall.dart               # Spaced repetition, 73 reciters, recall helpers
│   │       ├── branch_quiz_engine.dart            # Branch exams & Rabt distractors
│   │       └── quiz_academy_engine.dart           # 6 quiz modes, XP, levels & missed bank
│   └── ui/
│       ├── core/
│       │   ├── theme.dart                         # Kairouan Vellum (Light) & Royal Obsidian Gold (Dark)
│       │   ├── design_system/                     # Tokens, typography, motion & shared components
│       │   └── widgets/                           # Emblem, mind-map tree, canvas, player, 100 motifs
│       └── features/
│           ├── app_shell/view_models/             # AppViewModel (ChangeNotifier controller)
│           ├── onboarding/                        # Animated splash & onboarding flow
│           ├── home/                              # Dashboard, Journey Snapshot & Actionable Surahs
│           ├── surahs/                            # 114-Surah catalog, search, downloads & linear reader
│           ├── tree_study/                        # Interactive tree / canvas / overview study screen
│           ├── memorization/                      # Guided 4-step Hifz sheet & progress tab (حفظي)
│           ├── revision/                          # Exact-date calendar & smart reminders (المراجعة)
│           ├── quizzes/                           # Quiz Center & Thematic Nida' Atlas
│           └── settings/                          # Settings, Az-Zumar plaque & Sources/Licenses sheet
├── test/                                          # Canonical SHA-256, tree, quiz & widget tests (31 tests)
├── tool/                                          # Asset sync, tree pipeline, validator & icon generator
├── docs/                                          # Architecture, governance, specs & QA documentation
└── android/  ios/  web/                           # Native Flutter platform projects & 44 brand icons
```

---

## Documentation
- [PROJECT_DECISIONS.md](PROJECT_DECISIONS.md) • [OPEN_QUESTIONS.md](OPEN_QUESTIONS.md) • [RISKS.md](RISKS.md) • [AGENT_RULES.md](AGENT_RULES.md)
- [French Cahier des Charges](docs/cahier-des-charges/CAHIER_DES_CHARGES_AYAHATLAS.md)
- [Spike 0 Live Source & Audio Boundary Audit](docs/quality/spike-0-source-and-audio-audit.md)
- [Mind Map Specification](docs/content-governance/mind-map-specification.md) • [Multi-Riwaya Governance](docs/content-governance/quran-content-and-riwayat.md)
- [Technical Architecture](docs/architecture/technical-architecture.md) • [Security & Privacy](docs/architecture/security-and-privacy.md) • [Database Specification](docs/database/database-specification.md)
