# AyahAtlas — Open Questions & Discovery Queue

> **Last Updated:** `2026-12-20`  
> **Status:** Round 1 items have been **resolved and promoted** to [PROJECT_DECISIONS.md](PROJECT_DECISIONS.md). Rounds 2–3 carry **Principal Defaults** inside the specification suite so planning can complete cleanly; they remain open for founder override during the **Final Pre-Development Review (Task 6)**.

---

## Resolved Discovery Items (Round 1 + Visual Reference)

| ID | Topic | Resolution | Promoted To |
| --- | --- | --- | --- |
| `OQ-00` | Visual inspiration reference image | **Resolved.** Founder uploaded **Surah An-Naba (78, verses 1–20, slide 1/3)** (`media_1797801089317_887a6b38.jpg`). Visual grammar audited in [initial-research.md](docs/discovery/initial-research.md) and formalized as non-destructive clause projection (`PD-14`). | `PD-14`, `CD-10` |
| `OQ-01` | Launch Riwayat & MVP Pilot Scope | **Resolved (Option A + Benchmark #2).** Pilot #1 = **Surah An-Nazi'at (79)** across **Hafs Kufi (46)** + **Warsh Madani II (45)**; Visual Grammar Benchmark #2 = **Surah An-Naba (78)** (40 in both). | `CD-10` |
| `OQ-02` | Default Learning Methodology & MVP Modes | **Resolved (Option A).** **Thematic-First Guided Memorization** with 4 mandatory MVP modes: *Learn*, *Listen & Repeat*, *Active Recall*, *FSRS Review*. | `CD-11` |
| `OQ-03` | Scholarly Review Process & Launch Constraints | **Resolved (Option A + explicit beta badge).** Free closed beta first; multi-source tafsir grounding + cross-model AI review + founder sign-off for beta (*Beta* label); `awaiting_qualified_review` mandatory prior to broad public launch. | `CD-12` |

---

## Deferred Overrides (Rounds 2 & 3 — Carrying Principal Defaults for Task 6 Review)

The specifications assume the defaults below. Override any row during the **Final Pre-Development Review** before implementation starts:

| ID | Topic | Assumed Principal Default | Founder Override Prompt |
| --- | --- | --- | --- |
| `OQ-04` | **Child Accounts & Parental Consent** | Local-only Guest mode requires zero PII; cloud accounts for children (<13 US / <16 EU) require a **neutral age screen + Parental Gate + parent-managed profile** (`PD-11`). | Want parent-managed cloud profiles in MVP or Guest-only local mode for kids until Phase 2? |
| `OQ-05` | **Device Support & Offline Budget** | Minimum **Android 9 (API 28, 3 GB RAM)** / **iOS 15.1+**; ≤ **15 MB** offline pack per Surah/riwaya at 64 kbps (`TA-07`). | Any lower-end target devices (e.g., Android 8)? |
| `OQ-06` | **Arabic Copy Register & Preferred Reciters** | Calm, warm, dignified MSA (`PD-12`). Candidate Hafs reciters: *Al-Husary*, *Al-Minshawi*, *Mishary Al-Afasy*. Candidate Warsh reciters: *Yassin Al-Jazaery*, *Abdul Basit (Warsh)*, *Ibrahim Al-Dosary* (pending license & boundary audit). | Any specific favorite Hafs or Warsh reciters to prioritize? |
| `OQ-07` | **Timeline, Team & Operational Budget** | Solo/lean team budget profile: Supabase Free/Pro tier + Cloudflare R2/CDN for licensed audio + modest pay-per-token LLM review budget (pilot maps run on-demand, not at user runtime). | Confirm target beta window and monthly budget cap. |
| `OQ-08` | **AI Providers for Cross-Model Review** | Provider-agnostic adapter supporting distinct families for `generator` vs `independent_reviewer` vs `adversarial_challenger` (`PD-13`). | Which API keys (Anthropic / OpenAI / Gemini) are already provisioned? |
| `OQ-09` | **Formal French Cahier des Charges Style** | Comprehensive engineering & institutional specification (`PD-15`). | Confirm if an academic institution template or PFE formatting rubric must also be matched. |
| `OQ-10` | **Git Repository Visibility** | **Keep `wacim-abdellli/AyahAtlas` private** (`PD-12`) until all fonts, text, audio, and code licenses are verified for public hosting. | Confirm repo stays private during development. |

---

## Pre-Implementation External Verification Items (Non-Founder)

1. Download and archive exact KFGQPC `FONT-LICENSE.txt` and dataset license docs (`TA-01`).
2. Audit exact Surah 79 (45 vs 46) and Surah 78 (40) audio file counts and stop-boundaries in EveryAyah Warsh packs (`TA-02`).
3. Confirm written licensing terms for Quran Foundation API metadata/timing usage & commercial audio streaming (`R-03`).
4. Execute **Spike 0** (Arabic Uthmani typography + Skia hybrid pan/zoom + `expo-audio` looping) on real iOS and Android devices once coding is authorized.
5. Engage at least one qualified Quran/Tafsir scholar (with *Ijazah* or accredited tafsir credentials) prior to public launch (`CD-12`).
