# AyahAtlas — Quran Content Governance & Multi-Riwaya Specification

> **Phase:** Phase 2 Deliverable (Covers Part 20 Docs #14 & #15, Part 9)  
> **Last Updated:** `2026-12-20`

---

## 1. Supreme Integrity Principles

1. **Zero LLM Text Generation:** No language model may ever generate, reconstruct, autocomplete, or normalize canonical Quran text.
2. **Read-Only Immutability:** `canonical_verses` and `quran_editions` are locked against ordinary admin, Studio, or AI write operations. Only controlled, audited CLI/server import pipelines may insert new verified edition versions.
3. **Edition-First Identity:** Never model verses as a single global `surah:ayah` table. Every verse belongs uniquely to an exact `edition_id`.
4. **Zero Silent Fallback:** Text, font/script, verse numbering, mind map binding, and recitation audio must all resolve to compatible edition IDs. Any mismatch raises an explicit user-facing explanation rather than substituting another tradition.

---

## 2. Independent Quran Edition Model

Every supported edition is registered as a complete, self-describing tuple:

| Attribute | Hafs Pilot Edition (Candidate) | Warsh Pilot Edition (Candidate) |
| --- | --- | --- |
| **`edition_id`** | `kfgqpc-hafs-kufi-v1` | `kfgqpc-warsh-madani2-v1` |
| **Qira'ah** | 'Asim ibn Abi al-Najud (`عاصم`) | Nafi' al-Madani (`نافع`) |
| **Riwayah / Rawy** | Hafs (`حفص عن عاصم`) | Warsh (`ورش عن نافع — طريق الأزرق`) |
| **Counting School (*‘Ad al-Ay*)** | **Kufi** (`6,236` ayahs total) | **Madani II / Last** (`6,214` ayahs total) |
| **An-Nazi'at (79) Verse Count** | **46 verses** | **45 verses** |
| **An-Naba (78) Verse Count** | **40 verses** | **40 verses** |
| **Primary Text Source** | KFGQPC Official Digital Dataset | KFGQPC Official Digital Dataset |
| **Secondary Checksum Oracle** | Tanzil Uthmani (CC BY 3.0) *(normalized comparison log)* | Official KFGQPC print Mushaf spot-audit + `quran-meta` index check |
| **Required Font Edition** | KFGQPC Uthmanic Hafs (exact unaltered `.ttf`/`.otf`) | KFGQPC Uthmanic Warsh (exact unaltered `.ttf`/`.otf`) |
| **License Class** | KFGQPC Free-Use, No-Alteration, No-Resale *(verify `FONT-LICENSE.txt`)* | KFGQPC Free-Use, No-Alteration, No-Resale *(verify `FONT-LICENSE.txt`)* |

### Future Candidate Editions (Not Claimed Until Fully Verified)
- `Qaloon 'an Nafi'` (Madani II)
- `Shu'bah 'an 'Asim` (Kufi)
- `Al-Duri` / `Al-Susi` (Basran)

> **Policy:** An edition may only display `Supported` inside the app once verified text + compatible font + alignment spans + approved mind map bindings + clear license record all pass automated checks. Audio availability is reported **per reciter** independently so a verified text edition without a reciter yet clearly communicates audio status.

---

## 3. Cross-Edition Alignment Contract (`verse_edition_alignment`)

Because verse boundaries differ between counting schools, **no mind-map node or user mastery record may rely on raw verse numbers across editions**.

Instead, AyahAtlas maps equivalent textual passages using explicit alignment spans:

```text
Example — Surah An-Nazi'at (79), opening of the "Two Destinies" section:
  Hafs (Kufi, 46):    79:37  [فأما من طغى]   +  79:38  [وآثر الحياة الدنيا]
  Warsh (Madani II):  79:37  [فأما من طغى وآثر الحياة الدنيا]   (single verse span!)
```

*(Canonical Unicode strings are loaded exclusively from verified KFGQPC imports; the bracketed phrases above illustrate boundary structure only.)*

### Alignment Cardinality Support
- **1 : 1** (identical boundary — e.g., most verses in Surah An-Naba 78)
- **1 : N / N : 1** (one verse in Madani II spans two verses in Kufi, or vice versa — e.g., An-Nazi'at closing section)
- **M : N** (overlapping boundary shift between two rare schools)

### Deterministic Coverage Rules
1. Every verse in Edition A belongs to at least one alignment span.
2. Every verse in Edition B belongs to at least one alignment span.
3. No gaps, no inversions (`start_verse <= end_verse`), and contiguous ordering across the entire Surah.
4. **Mastery Translation:** When a learner switches from Hafs → Warsh, progress on a *thematic section* maps cleanly via section ID (semantic unit), while exact verse-level checkmarks map only when cardinality is `1:1` (for `1:N` / `N:1`, prompt calm partial confirmation rather than falsely marking half a verse memorized!).

---

## 4. Controlled Import Pipeline (Canonical Data Only)

```mermaid
flowchart LR
    Src["Official KFGQPC Package\n(Hafs / Warsh)"] --> Stage["Isolated Staging Parser\n(scripts/import-quran)"]
    Oracle["Secondary Oracle\n(Tanzil / Print Audit)"] --> Diff["Deterministic Diff &\nChecksum Engine"]
    Stage --> Diff
    Diff --> Check{"Exact Match &\nLicense Logged?"}
    Check -->|"No"| Block["Abort Import\nLog Discrepancy"]
    Check -->|"Yes"| Commit["Write Immutable Version +\nSHA-256 + Provenance Record"]
```

### Mandatory Provenance Fields Per Imported Asset
- `source_name`, `source_url`, `original_edition_id`, `source_version`
- `import_timestamp_utc`, `imported_by`
- `license_identifier`, `attribution_text`, `commercial_use_allowed`, `redistribution_allowed`, `offline_cache_allowed`, `ai_processing_allowed`
- `verification_method`, `verified_by`, `sha256_hash`
- `font_family_compatibility` & `text_encoding_standard` (Unicode NFC check without stripping Quranic marks!)

> **Normalization Warning:** **Never** run naive Unicode NFKC/stripping on stored canonical text. Keep raw canonical text untouched; maintain a separate derived `search_text_normalized` column strictly for search indexing.

---

## 5. Audio Edition Governance & Boundary Audit Protocol

Before linking **any** reciter audio edition (e.g., *Al-Husary*, *Al-Minshawi*, *Yassin Al-Jazaery*, *Abdul Basit Warsh*) to a Quran text edition:

1. **Riwaya Match Verification:** Confirm the recitation recording explicitly matches the Qira'ah/Riwayah/Tariq (e.g., Warsh 'an Tariq al-Azraq).
2. **File Count & Boundary Audit:**
   - For **Surah 79 (An-Nazi'at)**: verify whether the audio pack contains **46** (Kufi) or **45** (Madani II) ayah stops, and listen/spot-check the exact stop points around Kufi `79:33` (`وَلِأَنْعَامِكُمْ`) and `79:37` (`فَأَمَّا مَنْ طَغَى`).
   - For **Surah 78 (An-Naba)**: verify **40** exact ayah stops matching both Kufi and Madani II.
3. **Timing Integrity:** Require verified millisecond start/end timestamps (`timestamp_from`, `timestamp_to`) for continuous Surah files, OR exact verified ayah-by-ayah MP3 mappings. Never estimate timings by dividing duration!
4. **Bismillah Policy:** Explicitly record whether track `001` includes *Bismillah*, whether it is stored as `000`, or omitted (matching edition rules).
5. **Licensing & Caching Clearance:** Document streaming, offline mobile caching, and commercial-use permissions per host/reciter before public launch.

---

## 6. External Source & Rights Matrix Summary

| Asset / Provider | Stored in Git Repo? | Bundled/Cached Offline in App? | Sent to AI Drafting/Review? | Commercial Launch Ready? |
| --- | --- | --- | --- | --- |
| **KFGQPC Text & Fonts** | **No** *(private build artifact/CDN if private; check license)* | Subject to exact `FONT-LICENSE.txt` | Keep read-only references; verify license | Verify commercial terms before monetization |
| **Tanzil Hafs Oracle** | **No** *(downloaded at verify time)* | Only with CC BY 3.0 credit & backlink | Verification oracle only | Yes (verbatim + attribution + backlink) |
| **Quran Foundation API v4** | **STRICTLY NO** | Caching allowed w/ Dev account + credit | **STRICTLY NO** (ToS bans AI training/eval; avoid sending QF text to LLMs) | Non-resale only; comply w/ ToS |
| **Tafsir Citations (*Mukhtasar, Sa'di, Ibn Kathir, Ibn Ashur*)** | Metadata citations only | Short original summaries + source ref | Classical public-domain works OK; modern copyrighted works citation-only unless licensed | Verify publisher rights for modern texts |
| **Community Audio (EveryAyah / MP3Quran)** | **STRICTLY NO** | Verify per-reciter offline rights | Not applicable | Obtain written clearance prior to monetization |
