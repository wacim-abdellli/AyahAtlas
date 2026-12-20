# AyahAtlas — Spike 0 (M0) Live Source, Font & Audio Boundary Audit

> **Executed:** `2026-12-20`  
> **Toolchain Verified:** Node `v24.16.0`, npm `11.13.0`, pnpm `11.6.0`, Python `3.14.3`, Docker `29.6.2`  
> **Status:** `PASS (With Critical Audio Boundary Findings Logged)` — Hardware visual/audio device tests remain queued for physical Android/iOS devices.

---

## 1. Live EveryAyah Audio Boundary Audit (Proving Risk `R-02`!)

Direct HTTP `HEAD` probes run against EveryAyah directories revealed a **critical silent-misalignment hazard** that justifies AyahAtlas's `boundary_audit_ok` hard gate:

| Reciter / Directory | Riwayah Claimed | `079:045` | `079:046` | `079:047` | `078:040` | `078:041` | Actual Split School | Safe For KFGQPC Warsh Madani II (`45`)? |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `Husary_64kbps` | Hafs 'an Asim | `200` (95 KB) | `200` (138 KB) | `404` | — | — | **Kufi (46)** | N/A (matches **Hafs Kufi 46**) |
| `warsh_yassin_al_jazaery_64kbps` | Warsh 'an Nafi' | `200` (76 KB) | `200` (94 KB) | `404` | `200` (175 KB) | `404` | **Kufi (46)!** | **NO — BLOCKED** until re-sliced or paired to a Kufi-numbered Warsh edition! |
| `warsh_ibrahim_aldosary_128kbps` | Warsh 'an Nafi' | `200` (167 KB) | `200` (213 KB) | — | — | — | **Kufi (46)!** | **NO — BLOCKED** for Madani II (45) |
| `warsh_Abdul_Basit_128kbps` | Warsh 'an Nafi' | `200` (197 KB) | **`404`** | — | — | — | **Madani II (45)** | **CANDIDATE** *(requires human ear-audit at `79:33` & `79:37` before flipping `boundary_audit_ok = true`)* |

> **Impact:** Without this audit, blindly linking *Yassin Al-Jazaery* or *Ibrahim Al-Dosary* to KFGQPC Warsh Madani II text would have caused verses `37–45` to silently play the **wrong audio**. Our Edition Resolver and `V-13` validator enforce this rule in code.

---

## 2. Verified KFGQPC Multi-Riwaya Data & Font Source (`thetruetruth/quran-data-kfgqpc`)

Live GitHub API inspection confirmed availability of both pilot datasets and matching unaltered fonts (plus 6 future riwayat: `qaloon`, `shouba`, `doori`, `soosi`, `bazzi`, `qumbul`):

| Edition | Dataset File | Size | Font File(s) | Size |
| --- | --- | --- | --- | --- |
| **Hafs 'an Asim (Kufi)** | `hafs/data/hafsData_v18.json` | 3.58 MB | `hafs/font/hafs.18.ttf` / `.woff2` | 242 KB / 88 KB |
| **Warsh 'an Nafi' (Madani II)** | `warsh/data/warshData_v10.json` | 2.77 MB | `warsh/font/warsh.10.ttf` / `.woff2` | 256 KB / 91 KB |

*Note:* Downloaded raw datasets & font binaries are stored exclusively in gitignored `data/raw/` (`R-03` / `.gitignore`).

---

## 3. Remaining Physical-Device & External Verification Items

- [ ] Run Expo Dev Build on **1 physical Android (API 28–31, 3 GB RAM)** + **1 physical iOS (15.1+)** to capture KFGQPC Hafs & Warsh diacritic screenshots & measure pan/zoom FPS ≥ 55.
- [ ] Run physical-device `expo-audio` loop/seek/speed/background test (`A→B ×3`).
- [ ] Complete human ear-check of `warsh_Abdul_Basit_128kbps` Surah 79 tracks `032–045` and archive commercial audio/font license confirmations prior to public monetization.
