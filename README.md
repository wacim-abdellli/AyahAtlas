# Mathani — مَثاني

> **«كِتَابًا مُّتَشَابِهًا مَّثَانِيَ»** (الزمر: 23)

**Visual Quran memorization & learning mobile app built with Flutter.**

Mathani turns every Surah into an **interactive, branching mind-map tree** — connected color-coded ayah bubbles, smooth Bezier forks, shared rhetorical hubs (`أَلَمْ`, `لِنُخْرِجَ بِهِ`), opposing fate comparisons, custom vector visual memory icons (`rainCloud`, `mountains`, `sunLamp`, `gardenTree`, …), in-tree hide/cloze recall, edition-verified audio, and calm spaced revision.

- **Status:** Pure Flutter Mobile App (`iOS` & `Android`, Arabic RTL-first, EN/FR-ready)
- **Pilot #1:** Surah An-Nazi'at (`79`) — **Hafs Kufi (`46` verses)** & **Warsh Madani II (`45` verses)**
- **Visual Benchmark #2:** Surah An-Naba (`78`) — **Hafs & Warsh (`40` verses)**
- **Integrity Rules:** Zero hardcoded Quran text • Zero LLM-generated verses • Zero silent fallback between riwayat • Zero ads or tracking SDKs • Raw licensed assets strictly gitignored (`/assets/data/`, `/assets/fonts/`).

---

## Quick Start (Pure Flutter — Zero Node.js Needed)

```bash
flutter pub get
dart run tool/sync_quran_assets.dart   # Downloads & SHA-256 verifies KFGQPC Hafs & Warsh into gitignored assets/
flutter analyze                        # Static analysis (0 issues)
flutter test                           # Runs SHA-256, font, 40/40, 46/46, 45/45, FSRS & audio-guard tests
flutter run                            # Live hot-reload debug on connected Android/iOS device
```

---

## Clean Repository Structure

```text
Mathani/
  lib/
    main.dart                          # RTL MaterialApp shell, onboarding & 5-tab navigation
    data/
      surah_trees.dart                 # Declarative Surah 78 & 79 branching tree definitions
      services/
        canonical_asset_service.dart   # Offline KFGQPC canonical JSON loader
        audio_playback_service.dart    # audioplayers wrapper with zero silent fallback
    domain/
      models/quran_models.dart         # Immutable domain models
      use_cases/fsrs_and_recall.dart   # FSRS DSR scheduler, hide/cloze, non-destructive clause splitter
    ui/
      core/
        theme.dart                     # Warm Parchment Light & Midnight Ink Dark palettes
        widgets/
          ayah_visual_cue.dart         # 25 custom vector illustrations (zero OS emojis)
          surah_mind_map_tree.dart     # Interactive Bezier-curved Mind-Map Tree widget
      features/app_shell/view_models/
        app_view_model.dart            # MVVM ChangeNotifier state controller
  test/                                # Domain + SHA-256 canonical integrity tests
  tool/sync_quran_assets.dart          # Pure Dart KFGQPC offline asset sync CLI
  docs/                                # Full product specs, research, UX/UI & French Cahier des Charges
  android/  ios/  web/                 # Native Flutter platform targets
```

---

## Key Documentation
- [PROJECT_DECISIONS.md](PROJECT_DECISIONS.md) • [OPEN_QUESTIONS.md](OPEN_QUESTIONS.md) • [RISKS.md](RISKS.md) • [AGENT_RULES.md](AGENT_RULES.md)
- [French Cahier des Charges](docs/cahier-des-charges/CAHIER_DES_CHARGES_AYAHATLAS.md)
- [Spike 0 Live Source & Audio Boundary Audit](docs/quality/spike-0-source-and-audio-audit.md)
- [Mind Map Specification](docs/content-governance/mind-map-specification.md) • [Multi-Riwaya Governance](docs/content-governance/quran-content-and-riwayat.md)
