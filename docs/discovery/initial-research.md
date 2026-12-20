# AyahAtlas — Initial Discovery Research

> **Research Date:** `2026-12-20`  
> **Scope:** Quran text/font/audio sources, multi-riwaya numbering & licensing, competitor landscape, Hifz methodologies & SRS algorithms, mobile/rendering/audio stack, child privacy compliance, and preliminary pilot Surah context.  
> **Integrity Note:** Only findings verified from primary documentation and current research are stated as facts. Items requiring direct file/legal inspection prior to implementation are flagged explicitly in Section 7.

---

## 1. Quran Content Sources, Multi-Riwaya Reality & Licensing

### 1.1 Source Comparison Matrix

| Source | Multi-Riwaya Coverage | Verse Timings / Audio | Formats & Access | Key License & ToS Constraints | Recommended Role in AyahAtlas |
| --- | --- | --- | --- | --- | --- |
| **King Fahd Glorious Quran Printing Complex (KFGQPC)** (`qurancomplex.gov.sa`) | **Yes:** Hafs, Warsh, Qaloon, Shu'bah, Duri, Susi (plus QCF/Uthmani fonts) | No (text & typography authority) | CSV, JSON, SQL, XML, XLSX, HTML; Unicode Uthmani & QCF glyph fonts | Copyrighted by KFGQPC; free for digital apps/websites preserving integrity, **strictly no modification of text/glyphs and no standalone resale**. | **Primary canonical text & font source** for Hafs and Warsh (subject to direct `FONT-LICENSE.txt` inspection). |
| **Quran Foundation Developer API v4** (`api-docs.quran.foundation`) | **Partial/Comparative:** Hafs core scripts (`uthmani`, `imlaei`, `indopak`, glyph codes) + production-only **Qira'at variant matrices** (`/v4/qiraat/verses/{verse_key}`, scope `qiraat.read`) | **Yes:** Chapter & verse audio + millisecond word/verse timestamps (`timestamp_from`/`timestamp_to`) | REST (`apis.quran.foundation`) & SDKs (`@quranjs/api`, Python); OAuth 2.0 `client_credentials` (server-side only) | Free; no fixed rate limit enforced currently (honor `429 Retry-After`). In-app caching allowed with Developer Console account + attribution + sync. **NO raw data redistribution / NO bulk dumps in public GitHub repos.** **STRICT prohibition on AI/ML training, fine-tuning, or evaluation.** | **Selective server-side metadata, Qira'at cross-check & Hafs audio timing source** — never committed as raw dumps, never used for AI training/eval. |
| **Tanzil Project** (`tanzil.net`) | **No (Hafs only):** Medina Mushaf Uthmani & Simple variants | No | `.txt`, XML, SQL dumps | **CC BY 3.0**: verbatim copies only (no text alteration), credit Tanzil Project, retain copyright notice, include backlink to `tanzil.net`. | **Independent secondary verification oracle** (checksum cross-check) for Hafs canonical text. |
| **EveryAyah** (`everyayah.com`) | **Partial:** Includes Hafs + select Warsh reciters (`warsh_yassin_al_jazaery_64kbps`, `warsh_Abdul_Basit_128kbps`, `warsh_ibrahim_aldosary_128kbps`) | **Yes:** Ayah-by-ayah MP3s & XML/text timing files | Direct file directories | Informally distributed as free for Islamic/non-commercial use; commercial/re-hosting rights require direct verification per reciter/host. | **Candidate audio & timing source** for Warsh/Hafs — **must audit exact Surah 79 verse-boundary splits** before adoption. |
| **MP3Quran / QuranicAudio** | Broad reciter libraries (incl. Warsh on MP3Quran) | Primarily full-Surah streams; limited ayah segmentation | Streaming / downloads | Verify per-recording redistribution & offline caching rights prior to commercial release. | Secondary audio reference/streaming option. |

> **Community KFGQPC Tooling Noted (Verify Byte-for-Byte Against Official KFGQPC):** `thetruetruth/quran-data-kfgqpc` (packaged multi-riwaya CSV/JSON/SQL/XML), `quran-ws/kfgqpc-resources` (official mirror archive), `nuqayah/qpc-fonts` (web-ready font formats), and `quran-meta` (zero-dependency TypeScript cross-riwaya metadata covering 8 riwayat: Hafs, Warsh, Qalun, Shu'ba, Douri, Sousi, Bazzi, Qunbul).

### 1.2 Critical Technical Finding: Verse Numbering Divergence (`‘Ad al-Ay`)

Verse numbering is **not universal across riwayat**. In the science of *‘Ad al-Ay*:

| Tradition / School | Total Quran Ayahs | Surah An-Nazi'at (79) | Key Divergence in An-Nazi'at |
| --- | --- | --- | --- |
| **Kufi** (standard modern Hafs 'an Asim, Madinah Mushaf) | **6,236** | **46 verses** | Counts **both** `وَلِأَنْعَامِكُمْ` and `فَأَمَّا مَنْ طَغَى` as verse endings. |
| **Madani II / Last** (classical Warsh 'an Nafi' / KFGQPC Warsh) | **6,214** | **45 verses** | Differs at verse endings including **`فَأَمَّا مَنْ طَغَى`** (counted in Kufi as 79:37; **not** a verse ending in Madani I/II & Makki schools). |

*Note:* Some modern mass-printed Warsh mushafs harmonize verse numbers to Kufi (46) for reader convenience, while KFGQPC and classical Warsh traditions preserve Madani II (45).

**Architectural Implications:**
- **Never** use a raw `surah:ayah` string as a global primary key.
- Model every Quran edition independently (`edition_id` = Qira'ah + Riwayah/Rawy + Script + Counting School + Source Version).
- Map mind-map sections and verse groups using **edition-scoped verse references** and explicit `verse_edition_alignment` span mappings.
- **Audit Warsh audio files** before linking them: verify whether `warsh_yassin_al_jazaery_64kbps` (and others) are split into 46 (Kufi) or 45 (Madani II) files for Surah 79.

---

## 2. Competitor & Market Analysis

| Product | Primary Focus | Strengths | Key Limitations | Offline Support | Opportunity for AyahAtlas |
| --- | --- | --- | --- | --- | --- |
| **Tarteel AI** | AI Hifz voice checking & voice search | Real-time word-level mistake detection, hidden-ayah testing, "Shazam for Quran" | Key AI features behind paid subscription; struggles with subtle *makharij*; **no structural mind maps** | Limited (AI speech requires internet) | AyahAtlas owns the **visual structure & thematic memorization** layer Tarteel lacks—without mandatory cloud voice paywalls. |
| **Quran.com** | Reading, tafsir, translations & gapless audio | Open-source, ad-free, 80+ translations, word-by-word, strong audio repeat loops, Quran ID sync | Reference library, not a guided memorization coach; no spaced repetition or Surah mind maps | Yes (full offline text & audio packs) | Reuse proven audio/reading ergonomics while adding **interactive mind maps + active recall + FSRS**. |
| **Ayat (KSU)** | Academic digital Mushaf & multi-tafsir | Gold-standard accuracy, dozens of classical/contemporary tafsirs side-by-side, offline | Zero graphic mind mapping; dense academic UX not tailored to children/beginners or SRS | Yes | Match scholarly rigor in content governance while making learning visually intuitive for all ages. |
| **Ayati (Revision Planner)** | Hifz spaced-repetition planner | Supports Warsh & *rubu'* scheduling across 6 mastery levels, local audio self-review | No automated error checking; **no visual Surah structure or guided initial memorization** | Yes (local-first) | Combine Warsh-friendly SRS discipline with rich visual Surah architecture and active recall exercises. |
| **Moddakir** | Structured Hifz curriculum & live teacher correction | Strong accountability, daily *awrad*, certified remote teacher network | Task/curriculum-focused; lacks interactive visual mind mapping | Partial (remote classes online) | Serve self-directed visual learners and complement live *halaqat* before/between teacher sessions. |
| **Wahy** | Deep *Tadabbur* & reflection | Exceptional thematic framing, linguistic nuances, contemplative UX | Not a flowchart mind-map tool or active-recall memorization engine | Partial | Borrow calm, dignified Arabic aesthetic while adding structured recall & revision. |
| **Dedicated Quran Mind Map Apps** (*Quran Mind Map*, *المصحف التفصيل الموضوعي*, *مصحف البيان*) | Visual thematic division of Surahs | Connect central themes to verse clusters, *Ghareeb* definitions, *Asbab al-Nuzul* | Mostly static reference viewers; weak mobile pan/zoom ergonomics, limited/no audio looping, active recall, or FSRS | Usually offline | **Core AyahAtlas whitespace:** turn reviewed thematic mind maps into a true **interactive memorization, recall, audio & SRS engine** across multiple riwayat. |

**Differentiation Thesis:** Competitors divide into **reading libraries** (Quran.com, Ayat), **reflection guides** (Wahy), **static thematic diagrams** (Mind Map apps), **voice checkers** (Tarteel), and **revision planners** (Ayati, Moddakir). AyahAtlas unites **verified multi-riwaya visual Surah structure + guided memorization + active recall + adaptive FSRS revision** in one calm, mobile-native experience.

---

## 3. Quran Memorization Methodologies & Spaced Repetition

### 3.1 Traditional Pedagogical Frameworks
- **Sabaq / Sabqi / Manzil (3-Tier Daily Cycle):** *Sabaq* (new lesson), *Sabqi* (rolling daily review of the past 15–30 days), *Manzil/Dour* (cyclic long-term review of all memorized portions).
- **Al-Husun Al-Khamsah (The Five Fortresses):** Systematizes Hifz into five protective layers: (1) weekly look-ahead/preparation (listening + reading), (2) new lesson (*Sabaq*), (3) recent review (*Sabqi*), (4) **grouped connection (*Rabt*)** linking adjacent blocks/boundaries, and (5) long-term cyclic review (*Manzil*).
- **Mahdara Tradition (*Lawh*):** Mauritanian system emphasizing high-precision mastery and zero-tolerance oral recitation before progressing.

*Pedagogical Mapping:* **Visual Organization** directly powers *Al-Husun Al-Khamsah*'s **preparation** and ***Rabt* (connection)** layers by making logical transitions visible and memorable before rote repetition.

### 3.2 Algorithmic Spaced Repetition: FSRS vs SM-2

| Criterion | SM-2 (1987 Legacy) | FSRS (Free Spaced Repetition Scheduler, 2022+) |
| --- | --- | --- |
| **Memory Model** | Single rigid `Ease Factor` (starts at 2.5) | 3-component DSR model: **Stability (S)**, **Difficulty (D)**, **Retrievability (R)** |
| **Personalization** | Fixed global formula | Adapts parameters to actual user review history |
| **Handling Hard Verses (*Mutashabihat*)** | Prone to **"ease hell"** (repeatedly shortens intervals permanently) | Recovers gracefully without punishing long-term intervals |
| **Late / Missed Reviews** | Weak modeling | Accurately accounts for overdue elapsed time |
| **Efficiency** | Baseline | **~20–30% fewer daily reviews** for the same target retention (~90%) |

**Recommendation:** Adopt **FSRS** as the underlying scheduling engine (`PD-10`), tracking **both thematic section units and boundary transitions** while strictly separating *self-reported mastery* from *objective active-recall exercise results*. Never claim an algorithm replaces a qualified teacher for *Tajweed* or *makharij* correction.

---

## 4. Platform, Rendering & Technical Architecture Evaluation

### 4.1 Mobile App Framework
- **Candidate:** **React Native + Expo (SDK 54/55, TypeScript, New Architecture)**.
- **RTL Readiness:** Configure `supportsRTL: true` in `app.json` for iOS & Android; manage direction with `I18nManager`; use logical properties (`marginStart`/`marginEnd`, `start`/`end`) and mirror directional icons explicitly.

### 4.2 Arabic Uthmani Rendering & Mind Map Canvas

| Approach | Arabic Uthmani Diacritics | Pan/Zoom Performance (Large Maps) | Suitability |
| --- | --- | --- | --- |
| **Pure `react-native-svg` (`<SvgText>`)** | Frequent shaping/diacritic positioning defects on Android/iOS | Stutters with hundreds of native vector view nodes | **Rejected** (`RA-03`) for interactive mind maps |
| **Pure `@shopify/react-native-skia`** | Requires verifying HarfBuzz/ICU shaping tables across OS versions (risk of dropped/shifted harakat) | **60/120 FPS GPU-accelerated** via Reanimated shared values | Strong for edges, shapes, highlights, pan/zoom |
| **Hybrid: Skia Canvas + OS-Shaped Native `<Text>` Node Overlays** | **Native OS HarfBuzz/CoreText shaping** (highest fidelity with bundled KFGQPC `.ttf`/`.otf`) | Fast GPU canvas for paths/edges/grid; virtualized node overlays in Study/Overview | **Recommended (`PD-07`) — validate in real-device Spike (ADR-002)** |

### 4.3 Graph Layout Engines: ELK vs Dagre

| Engine | Supported Layouts | Compound / Nested Thematic Groups | Bundle & Runtime |
| --- | --- | --- | --- |
| **Dagre** | Basic directed flowcharts (TB/LR) | Limited | Lightweight, JS |
| **ELK (`elkjs`)** | Layered flowcharts, trees, radial, compound recursive graphs, comparison alignments | **Excellent** | Heavier; best run **precomputed in Content Studio / server** rather than on mobile UI thread |

**Recommendation:** Use **`elkjs`** inside the Next.js Content Studio to generate deterministic layouts per Surah mind-map version with **mobile-tuned viewport presets** (Overview vs Study), persisted as versioned coordinates so the mobile app renders instantaneously offline.

### 4.4 Audio Playback Engine: `expo-audio` vs `react-native-track-player`

| Library | License | New Architecture | Background & Lock-Screen Controls | Recommendation |
| --- | --- | --- | --- | --- |
| **`expo-audio` (SDK 54/55)** | **MIT** (free commercial & personal) | Native Expo Module | Yes (`enableBackgroundPlayback: true` config plugin, `useAudioPlaylist`, lock-screen/notification controls) | **Primary candidate (`PD-08`)** — validate gapless verse-loop precision & speed control in real-device Spike |
| **`react-native-track-player` v5** | **Paid commercial license** for for-profit apps | Yes | Industry standard (ExoPlayer/AVPlayer headless service, CarPlay/Android Auto) | Hold as fallback only if `expo-audio` fails real-device benchmarks |
| **`react-native-track-player` v4.1.2** | Apache-2.0 | **No** | Legacy headless service | Rejected for new Expo New-Arch codebase |

### 4.5 Backend, Offline Sync & Internal Studio
- **Backend:** **Supabase** (PostgreSQL + Row-Level Security + Auth + Edge Functions / server-side workers for AI orchestration, secrets, and verified content imports).
- **Offline-First Local Storage:** **`expo-sqlite`** storing verified edition metadata, downloaded mind maps, and local progress (enabling immediate Guest access without login). Mutations write locally first and enqueue to a transactional **Outbox table** with idempotency keys, syncing to Supabase via `@react-native-community/netinfo` triggers. *(PowerSync remains a viable future option if bidirectional sync complexity grows.)*
- **Internal Studio:** **Next.js + TypeScript** consuming shared workspace packages (`shared-types`, `domain`, `content-engine`, `validation`).

---

## 5. Child Privacy & App Store Compliance

Because children are part of the confirmed target audience (`CD-01`), the following frameworks apply globally:

- **COPPA (US, under 13):** Requires direct parental notice and **Verifiable Parental Consent (VPC)** before collecting PII (names, emails, persistent IDs, IP, audio recordings).
- **GDPR-K (EU/UK, ages 13–16 depending on member state):** Plain-language child-friendly transparency + parental consent for data processing.
- **Google Play Families Policy:** Requires Families program declaration, **pre-certified child-safe SDKs only**, **no personalized/behavioral ads**, and neutral age screen if mixed-audience.
- **Apple App Store (Kids Category & Parental Frameworks):** Prohibits third-party behavioral analytics/ad tracking transmitting PII; leverage Apple's *Declared Age Range API* and *PermissionKit* where appropriate.

**Design Implications for AyahAtlas (`PD-11`):**
1. Zero ads and zero third-party behavioral analytics or fingerprinting SDKs.
2. Offline-first **Guest mode** storing progress locally—no account or email required to learn.
3. **Parental Gate** before external links, purchases, settings, or child account creation.
4. No microphone activation or voice recording without explicit user action and informed consent.

---

## 6. Preliminary Scholarly Thematic Context — Surah An-Nazi'at (Surah 79)

> **⚠️ DISCOVERY CONTEXT ONLY — NOT APPROVED MIND MAP CONTENT.**  
> This preliminary outline is drawn from classical and contemporary tafsir literature solely to confirm Surah An-Nazi'at's suitability as a pilot (`OQ-01`). It must pass the full AI generation, deterministic validation, cross-model adversarial review, founder review, and qualified scholarly approval pipeline (`CD-03`) before entering the app.

Grounded across *Al-Tahrir wa al-Tanwir* (Ibn Ashur), *Al-Mukhtasar fi al-Tafsir*, and thematic tafsir references, Surah An-Nazi'at (Makkan; **46 verses in Hafs/Kufi**, **45 verses in Warsh/Madani II**) centers on **affirming Resurrection and Reckoning, awakening heedless hearts, and warning of the Hour**. Its five sequential thematic arcs (shown here using Kufi verse ranges for reference only):

1. **Oaths by the Angels (Kufi 1–5):** Swearing by angels' actions (*Al-Nazi'at, Al-Nashitat, Al-Sabihat, Al-Sabiqat, Al-Mudabbirat*) to magnify the certainty of Resurrection.
2. **Terrors of the Day of Resurrection (Kufi 6–14/15):** *Al-Rajifah* & *Al-Radifah*, trembling hearts, humbled eyes, skeptics' objection ("reduced to decayed bones?"), answered by a single blast bringing them to *Al-Sahirah*.
3. **Story of Musa & Fir'awn (Kufi 15/16–26):** Historical warning against tyranny and denial of signs—culminating in Allah seizing Fir'awn as an exemplary punishment (*nakal al-akhirati wa al-ula*) for whoever fears.
4. **Cosmic Proofs of Allah's Power (Kufi 27–33):** Rational proof that creating the heavens, night/day, earth, mountains, water, and pastures is greater than resurrecting humanity.
5. **Two Destinies & Reality of the Hour (Kufi 34–46):** Side-by-side moral contrast (*man tagha* → Hellfire vs *man khafa maqama rabbihi* → Paradise), followed by the closing question/answer on the timing of the Hour (known only to Allah; life appearing as merely an evening or its morning).

*(Notice the exact visual richness: sequential narrative, Q&A, rational proof, and a natural two-sided contrast—plus Kufi vs Madani II boundary divergence in the closing half.)*

---

## 7. Research Source Index & Pending Verification Checklist

### Verified Sources Accessed (`2026-12-20`)

| Source / Reference | URL | Key Facts Verified |
| --- | --- | --- |
| Quran Foundation API Docs | `https://api-docs.quran.foundation/` | OAuth 2.0 `client_credentials`, granular scopes, `qiraat.read` (prod-only), `/resources/tafsirs`, millisecond timings, rate-limit policy, caching rules, non-redistribution & **no AI training/eval** ToS. |
| Quran.com Developer Portal | `https://quran.com/devs` | `@quranjs/api` SDK, Quran ID PKCE sign-in, ecosystem overview. |
| Tanzil Download & License | `https://tanzil.net/docs/download`, `https://tanzil.net/docs/text_license` | Hafs-only Medina Mushaf text formats, **CC BY 3.0** verbatim/attribution/backlink rules. |
| KFGQPC Tech Portal | `https://qurancomplex.gov.sa/en/techquran/dev/` | Official Hafs, Warsh, Qaloon, Shu'bah, Duri, Susi datasets & Uthmani/QCF fonts; no-modification proprietary free license. |
| KFGQPC Community Mirrors & Metadata | `https://github.com/thetruetruth/quran-data-kfgqpc`, `https://github.com/quran-ws/kfgqpc-resources` | Packaged JSON/CSV/SQL/XML data mirrors and `quran-meta` 8-riwaya index tool. |
| Tafsir APIs & Datasets | `https://tafsir.app/`, `https://quranenc.com/`, `https://mokhtasr.com/`, `https://github.com/spa5k/tafsir_api`, QUL (`tarteel.ai`) | Quran Foundation hosts classical Arabic tafsirs (Ibn Kathir, Tabari, Sa'di, Muyassar); Tafsir.app indexes 40+ works incl. *Al-Tahrir wa al-Tanwir* (modern edition copyright applies); QuranEnc is free keyless with attribution/unchanged rules; `spa5k/tafsir_api` uses CC BY-ND 4.0 on portions; Al-Mukhtasar provides dedicated API/app ecosystem. |
| EveryAyah & Audio Hubs | `https://everyayah.com/`, `https://quranicaudio.com/`, `https://mp3quran.net/` | Warsh reciter directories (`yassin_al_jazaery`, `Abdul_Basit`, `ibrahim_aldosary`) and timing files. |
| Competitor Apps | `tarteel.ai`, `quran.com`, `ayati.org`, Ayat KSU, Moddakir, Wahy, Quran Mind Map | Feature comparison, offline limits, paywalls, and thematic mapping gap. |
| Expo & Audio / Rendering Docs | `expo.dev` (`expo-audio`, `expo-sqlite`), `@shopify/react-native-skia`, `elkjs` | SDK 54/55 background audio/lock-screen controls (MIT), RNTP v5 commercial license, Skia vs SVG Arabic shaping. |
| Child Privacy Regulations | FTC COPPA (`ftc.gov`), Google Play Families Policy, Apple Kids / PermissionKit | Age thresholds, VPC, Parental Gate, zero behavioral tracking SDKs. |

---

## 8. Visual Inspiration Audit — Founder Reference Image (Surah An-Naba, 78:1–20)

- **Asset Inspected:** `media_1797801089317_887a6b38.jpg` (uploaded `2026-12-20`; depicts **Surah An-Naba (78)**, verses 1–20, slide 1/3).
- **Verse-Count Note (`‘Ad al-Ay`):** Unlike Surah An-Nazi'at (**46 Kufi / 45 Madani II**), Surah An-Naba has **40 verses in both Hafs (Kufi) and Warsh (Madani II)** *(only Basran counts 41)*. Keeping An-Nazi'at as Pilot #1 stress-tests numbering divergence; An-Naba serves as Visual Grammar Benchmark #2 (`CD-10`).
- **Effective Visual Mechanics Adopted into AyahAtlas:**
  1. **Natural RTL reading flow** (top-right → down → next column on left).
  2. **Semantic color coding** (cool teal/blue for Questioning & Judgment; warm amber/gold for Allah's Signs in Creation).
  3. **Distinct ayah-number badges** visually anchoring every verse card.
  4. **Shared rhetorical stem & cause hubs** (`أَلَمْ` branching horizontally into 3 parallel creation cards for 78:6–8; `لِنُخْرِجَ بِهِ` branching into 3 outputs across 78:15–16).
  5. **Subtle, dignified concrete visual anchors** (rain cloud, tree, sun, mountains) aiding memory for visual learners and children without distracting decoration.
- **Mobile & Integrity Flaws Fixed by AyahAtlas:**
  1. **Dense static 3-slide poster** → replaced by interactive **Overview** + focused **Study** mode with smooth pan/zoom.
  2. **Visual splitting of verses across bubbles** → modeled strictly as **non-destructive display-layer clause projections** (`PD-14`), never altering immutable canonical verse strings.
  3. **Passive, Hafs-only diagram** → wired to edition-synchronized audio, progressive hiding, active recall, and FSRS review across Hafs & Warsh.

### Pending Direct Inspections (Before Implementation)
- [ ] Download and archive exact KFGQPC `FONT-LICENSE.txt` and dataset license terms for Hafs & Warsh editions.
- [ ] Inspect exact **Surah An-Nazi'at** (45 vs 46) and **Surah An-Naba** (40) audio file counts and verse stop-boundaries in EveryAyah Warsh packs.
- [ ] Verify written/legal interpretation of Quran Foundation ToS regarding non-training LLM inference vs strictly excluding QF text from AI prompts.
- [ ] Audit exact publisher copyright status for modern tafsir texts (*Al-Tahrir wa al-Tanwir*, *Al-Mukhtasar*) so only authorized metadata/citations are stored.
- [ ] Run real-device **Arabic Typography & Rendering Spike** (ADR-002) with official KFGQPC Hafs & Warsh fonts.
- [ ] Run real-device **Audio Engine Spike** testing `expo-audio` verse-range looping, seeking, speed, and background lock-screen stability.
- [ ] Engage a qualified Quran/Tafsir scholar prior to promoting any beta mind map to public `published` status (`CD-12`).
