# AyahAtlas — Technical Architecture & ADRs

> **Phase:** Phase 4 Deliverable (Covers Part 20 Doc #20 & Part 7)  
> **Last Updated:** `2026-12-20`

---

## 1. High-Level System Architecture

```mermaid
flowchart TB
    subgraph Clients["Client Applications"]
        Mobile["apps/mobile\nReact Native + Expo SDK 54/55\nTypeScript • RTL • Offline-First"]
        Studio["apps/admin\nNext.js (App Router) + TS\nInternal Review Studio"]
        FutureWeb["apps/web (Phase 3 Future)\nPublic Responsive Web"]
    end

    subgraph Shared["Shared TypeScript Packages"]
        ST["packages/shared-types"]
        DOM["packages/domain (FSRS, Edition Resolver, Recall)"]
        CE["packages/content-engine (ELK layout, Clause Slice)"]
        VAL["packages/validation (14 Deterministic Validators)"]
        DS["packages/design-system (Tokens & Themes)"]
    end

    subgraph Local["Device Local Layer (Mobile)"]
        SQLite["expo-sqlite\n(Verified Packs + Progress + Outbox)"]
        FS["App File Cache\n(Licensed Audio & Fonts)"]
    end

    subgraph Backend["Supabase + Server Workers"]
        Auth["Supabase Auth + RBAC"]
        PG["PostgreSQL (4 Isolated Domains + RLS)"]
        EF["Edge Functions / Server Workers\n(Secrets, Imports, Sync, AI Pipeline)"]
        CDN["Object Storage / CDN\n(Immutable Signed Map Packs & Licensed Audio)"]
    end

    subgraph External["External Verified Providers (Server-Only)"]
        KFGQPC["KFGQPC Datasets & Fonts\n(Controlled CLI Import)"]
        QF["Quran Foundation API v4\n(Metadata/Timings Only — NO AI/NO Dumps)"]
        LLMs["Multi-Provider LLM APIs\n(Distinct Generator / Reviewer / Challenger)"]
    end

    Mobile --> Shared
    Studio --> Shared
    Mobile <--> SQLite
    Mobile <--> FS
    SQLite <-->|"HTTPS Sync (Outbox)"| EF
    Mobile -->|"Signed Read"| CDN
    Studio <--> Auth & EF
    EF <--> PG
    EF --> LLMs
    KFGQPC -. "Verified Import Script" .-> PG
    QF -. "Server Proxy Only" .-> EF
```

---

## 2. Target Monorepo Structure (To Be Scaffolded ONLY After Implementation Approval)

```text
ayah-atlas/
  apps/
    mobile/                # Expo SDK 54/55 (iOS & Android), New Architecture, expo-router
    admin/                 # Next.js App Router (Internal desktop Content & Review Studio)
  packages/
    shared-types/          # Canonical DTOs, Edition tuples, Mind Map JSON types, i18n keys
    domain/                # Pure TS: Edition Resolver, FSRS engine, Recall evaluators, Sync reducer
    content-engine/        # ELK (elkjs) deterministic layout presets, clause projection helpers
    validation/            # 14 deterministic code validators (V-01 through V-14) + Zod schemas
    design-system/         # Light/Dark semantic palettes, typography scale, spacing, radii tokens
  infrastructure/
    supabase/              # Migrations, RLS policies, Edge Functions, seed scripts (no raw dumps)
  scripts/                 # Controlled Quran/font import, checksum audit, audio boundary verifier
  tests/                   # Cross-package integration, integrity, RLS & E2E suites
  docs/                    # Full living documentation suite + French Cahier des Charges
```

---

## 3. Architecture Decision Records (ADRs)

### `ADR-001` — React Native + Expo (SDK 54/55, TypeScript, New Architecture)
- **Context:** Need a native iOS/Android mobile-first app with Arabic RTL, custom fonts, offline SQLite, GPU canvas, background audio, and fast iteration by a lean team.
- **Decision:** Use **Expo (managed/prebuild with Dev Client)**, TypeScript strict mode, and React Native New Architecture (`supportsRTL: true`, `I18nManager`, logical styling).
- **Consequences:** Rapid cross-platform delivery and shared TypeScript packages with Next.js; native dependencies (`skia`, `expo-audio`, `expo-sqlite`) require custom Expo Dev Builds (not plain Expo Go).

### `ADR-002` — Hybrid Mind Map Rendering (`@shopify/react-native-skia` + Native `<Text>` Overlays)
- **Context:** Pure `react-native-svg` (`<SvgText>`) exhibits Arabic Uthmani diacritic defects and pan/zoom lag. Pure Skia excels at 60/120 FPS edges/shapes but requires strict HarfBuzz/ICU verification for stacked Quranic harakat.
- **Decision:** Render canvas grid, curved semantic edges, dashed indicators, thematic container shapes, and highlight rings via **GPU Skia + Reanimated**; render crisp **Uthmani Arabic verse text inside OS-shaped native `<Text>` overlays** synced to the same transform matrix (virtualized to visible viewport).
- **Validation Gate:** Must pass **Spike 0** on real low/mid-tier Android (API 28) and iOS (15.1+) devices using official KFGQPC Hafs & Warsh fonts.

### `ADR-003` — Studio-Precomputed Deterministic Layouts (`elkjs`)
- **Context:** Running `elkjs` synchronously on mobile UI threads stalls low-end phones and inflates JS bundle size.
- **Decision:** Run **`elkjs`** inside the **Next.js Content Studio** when drafting/publishing a map version. Export deterministic node/edge coordinates for 3 breakpoints (`compact_phone`, `large_phone`, `tablet_desktop`) inside the signed offline pack.
- **Consequences:** Sub-300 ms offline Overview load, zero mobile layout jitter, identical visual predictability for founders/scholars inspecting the Mobile Preview Simulator.

### `ADR-004` — Audio Engine (`expo-audio`, MIT) With RNTP Fallback Trigger
- **Context:** `react-native-track-player` v5 introduced commercial licensing for for-profit apps; v4 lacks RN New Architecture support.
- **Decision:** Default to **`expo-audio` (MIT)** supporting background playback, lock-screen controls, and playlists natively in Expo SDK 54/55.
- **Fallback Trigger:** Re-evaluate commercial RNTP v5 (or dedicated native wrapper) **only** if Spike 0 proves `expo-audio` cannot achieve reliable ayah-range looping, seeking (< 100 ms error), speed adjustment, or background stability.

### `ADR-005` — Offline-First `expo-sqlite` + Transactional Outbox Sync
- **Context:** Learners frequently memorize offline (commute, masjid, airplane mode, children without Wi-Fi) and Guest users have no account.
- **Decision:** `expo-sqlite` is the **single source of truth** on the device. All learning mutations write locally inside an atomic SQLite transaction and append an event row (`idempotency_key` UUID) to `sync_outbox`. When online + signed in (`netinfo`), the sync engine pushes batches idempotently to Supabase Edge Functions, then pulls server delta events.
- **Consequences:** Zero network blockers, resilient partial-offline recovery, effortless Guest → Account upgrade path.

### `ADR-006` — 4-Domain Database Isolation & Immutable Canonical Quran Text
- **Context:** Quranic integrity requires preventing ordinary editors, AI jobs, or user actions from ever corrupting canonical text (`CD-06`).
- **Decision:** Partition PostgreSQL into **4 strictly isolated logical domains** (`canonical`, `content_maps`, `governance_ai`, `learner_progress`) with database-level immutability triggers + RLS revoking `UPDATE`/`DELETE` on `canonical.*` from every application role.

### `ADR-007` — Pure TypeScript FSRS Engine Inside `packages/domain`
- **Context:** Need scientifically grounded spaced repetition that avoids SM-2 "ease hell" and works 100% offline.
- **Decision:** Implement **FSRS** (Stability, Difficulty, Retrievability) as a deterministic, zero-network module shared across mobile (local immediate scheduling) and server (cross-device recomputation/audit), separating self-reported ratings from objective active-recall scores.

### `ADR-008` — Multi-Model Provider-Agnostic AI Orchestration
- **Context:** Repeated calls to one model are not independent review (`Part 10.1 Step 5`).
- **Decision:** Route Steps 2, 4, and 5 through a server-side `LLMReviewProvider` interface enforcing **distinct model families** between generation and reviews, persisting raw structured JSON reports, token counts, prompt template hashes, and source bundle hashes.

---

## 4. Offline Pack Delivery & Integrity Flow

1. User taps **Download Surah Pack** (e.g., `surah-79` + `kfgqpc-warsh-madani2-v1`).
2. App fetches signed **Pack Manifest** (`pack_id`, `version`, `edition_id`, `size_bytes`, `sha256`, `files[]`).
3. Streams files to temp directory with resumable progress bar → verifies **SHA-256 hash** per file.
4. Atomically inserts verified text/map rows into `expo-sqlite` and moves licensed audio files into permanent cache.
5. Partial failure triggers clean rollback—never leaves a corrupted half-Surah on device.
