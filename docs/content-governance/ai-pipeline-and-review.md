# AyahAtlas — AI Mind Map Generation & Multi-Stage Review Specification

> **Phase:** Phase 2 Deliverable (Covers Part 20 Doc #16, Part 10 & `CD-03`/`CD-12`)  
> **Last Updated:** `2026-12-20`

---

## 1. Core Principle: Process Rigor ≠ Scholarly Certification

AI accelerates drafting, detects inconsistencies, and stress-tests structural logic—but **AI cannot certify the correctness of its own religious interpretations**.

Every mind map creation **and every subsequent modification** runs through an auditable 8-step quality pipeline. Nothing can silently bypass validation or reach learners unreviewed.

---

## 2. The 8-Step Controlled Production Pipeline

```mermaid
flowchart TD
    S1["Step 1: Source Preparation\n(Immutable KFGQPC Text + Metadata +\nApproved Tafsir Citations)"] --> S2["Step 2: AI Analysis & Proposal\n(Generator Model A)"]
    S2 --> S3["Step 3: Deterministic Code Validators\n(14 Hard Automated Checks)"]
    S3 -->|"Fail"| Fix["Return Structured Error Report\nto Draft / Editor"]
    S3 -->|"Pass"| S4["Step 4: Independent AI Review\n(Distinct Model Family B)"]
    S4 -->|"Issues Found"| Revise["Revise Draft\n(Keep Prior Version Immutable)"]
    Revise --> S3b["Re-Run Deterministic Validators"]
    S3b --> S5["Step 5: Adversarial Second Review\n(Model C or B+Strict Diff Prompt)"]
    S4 -->|"Clean Pass"| S5
    S5 -->|"Blocker"| Fix
    S5 -->|"Pass"| S6["Step 6: Human Founder Review\n(Content Studio UI)"]
    S6 -->|"Beta Label Only"| Beta["beta_published\n(Closed Beta — Visible Beta Badge)"]
    S6 -->|"Request Changes"| Revise
    S6 -->|"Promote to Public"| S6b["Step 6b: Qualified Scholar Gate\n(awaiting_qualified_review)"]
    S6b -->|"Approve"| S7["Step 7: Final Regression Check\n(Full Validator Suite)"]
    S6b -->|"Corrections"| Revise
    S7 -->|"Pass"| S8["Step 8: Published\n(Immutable Public Release)"]
```

### Step-by-Step Contracts

| Step | Actor / System | Inputs | Outputs | Hard Blocking Rule |
| --- | --- | --- | --- | --- |
| **1. Source Prep** | Deterministic Script | `edition_id`s, verified KFGQPC verses, approved tafsir catalog refs, alignment spans | Signed Source Context Packet (`source_bundle_hash`) | Abort if any checksum fails or Quran Foundation restricted data enters AI prompt bundle. |
| **2. AI Proposal** | **Generator Model A** | Source Context Packet (read-only verse IDs + approved thematic outlines) | Proposed JSON draft: themes, sections, subsections, clause projection offsets, typed edges, Arabic labels, short recall hints, citations | **Zero raw Quran text rewriting allowed.** Every claim cites a source ID or sets `is_editorial_hypothesis: true`. |
| **3. Automated Validation** | **Pure TypeScript Code** (`packages/validation`) | Draft JSON + Canonical Editions | Pass/Fail report across **14 deterministic checks** (Section 3) | **Hard block** — AI review cannot even start until all code validators pass. |
| **4. Independent Review** | **Distinct Model Family B** | Draft JSON + Validator Report + Source Packet | Structured Critique JSON (`issues[]` with `severity`, `category`, `node_or_edge_id`, `source_ref`, `suggested_fix`, `status`) | Any `critical` or `high` issue blocks advancement. |
| **5. Adversarial Review** | **Model C** (or Model B in clean blind adversarial role if only 2 providers provisioned) | Initial Draft v1, Review v1, Revised Draft v2, Validator Reports | Adversarial Verdict comparing whether prior critiques were genuinely solved without introducing regressions or unsupported claims | Detects sycophantic/rubber-stamp edits and unresolved disagreements. |
| **6. Founder Review** | Founder (`owner` role) | Studio Overview + Mobile Simulator + Diff + Citations + AI Findings | `Approve for Beta` / `Request Changes` / `Reject` / `Submit to Scholar` | Requires authenticated `owner` session + reason note. |
| **6b. Qualified Scholar Gate** | Accredited Scholar (`qualified_scholar` role) | Complete package + thematic citations + flagged hypotheses | Signed Approval Record (reviewer name/credential hash, scope, date, sign-off) | **Mandatory DB constraint** before status can enter `published` (`R-12`). |
| **7. Final Regression** | Deterministic Script | Exact locked candidate JSON | Regression certificate + precomputed `elkjs` layouts for 3 breakpoints | Any minor edit after approval resets status to `draft` and restarts Steps 3–7! |
| **8. Publication** | Release Service | Approved candidate + signed layouts + audio audit record | Immutable `published` version; prior version marked `superseded` | Atomic database transaction + CDN bundle hash refresh. |

---

## 3. The 14 Deterministic Code Validators (`packages/validation`)

Executed purely in deterministic TypeScript (never delegated to an LLM):

1. `V-01` **Canonical Text Hash Match:** Every referenced verse checksum equals the immutable imported edition record.
2. `V-02` **Edition Identity Integrity:** Every `edition_id` exists, is verified, and matches its Qira'ah/Riwayah/counting school tuple.
3. `V-03` **Contiguous Full Coverage:** Every verse in every bound edition (e.g., 1–46 Hafs AND 1–45 Warsh) appears in **exact contiguous order** with zero gaps.
4. `V-04` **No Duplicate Primary Ownership:** No verse is assigned as a primary member of two different thematic sections.
5. `V-05` **Valid Verse Ranges:** `start_verse <= end_verse` and within Surah bounds for that specific edition.
6. `V-06` **Cross-Edition Alignment Consistency:** Every section's Hafs range aligns cleanly with its Warsh range via `verse_edition_alignment` spans.
7. `V-07` **Clause Projection Reassembly (`PD-14`):** Concatenating projected slices for any split verse (`أَلَمْ`, `لِنُخْرِجَ بِهِ`) reproduces the exact canonical verse string with zero altered/dropped characters or diacritics.
8. `V-08` **Graph Hierarchy & Acyclicity:** Valid parent chain (`theme → section → subsection → verse_ref`); zero cyclic parent loops.
9. `V-09` **Zero Orphan Nodes:** Every non-root node has a valid parent or at least one valid structural connection.
10. `V-10` **No Broken Edges:** Every `from_node_id` and `to_node_id` resolves to an existing node in the same map version.
11. `V-11` **Typed Semantic Edges Only:** Every edge uses one of the 9 approved relationship codes with a non-empty Arabic label.
12. `V-12` **Citation / Hypothesis Flagging:** Every thematic section, contrast, and non-sequential edge has either a valid `source_id` citation or explicit `is_editorial_hypothesis: true`.
13. `V-13` **Audio Reference Verification:** If audio is bound to the map version, confirm the audio edition's verified `edition_id` matches identically (zero silent Hafs-on-Warsh binding).
14. `V-14` **Publishing Metadata & Schema Validity:** Valid Zod schema, SemVer, non-empty Arabic title, valid design color tokens, valid icon keys, zero unapproved URLs/HTML.

---

## 4. Independent Reviewer Evaluation Rubric (Steps 4 & 5)

| Dimension | Critical Questions Challenged | Auto-Fail Trigger |
| --- | --- | --- |
| **Tafsir Grounding** | Does each thematic boundary reflect established tafsir rather than arbitrary grouping? | Uncited claim presented as fact, or contradicts consensus tafsir. |
| **Theological Precision** | Are labels regarding Allah's attributes, angels, prophets, Hellfire, and Paradise accurate and dignified? | Speculative, metaphorical distortion, or disrespectful wording. |
| **Logical Flow & *Rabt*** | Do transitions reflect the actual Surah progression? Are `cause_consequence` and `contrast` edges genuinely warranted? | Invented connection created merely to make the diagram look symmetric. |
| **Clarity for All Ages** | Are Arabic titles concise, natural, free of spelling errors, and understandable to beginners/children without dumbing down? | Awkward AI-translated Arabic, overly academic jargon on `simple` tier, or misleading shorthand. |
| **Hierarchy Balance** | Are sections sized sensibly for mobile memorization (typically 3–10 verses per study section)? | Single giant 25-verse block or excessive 1-verse fragmentation. |
| **Visual Clause Safety** | Do shared-stem hubs clarify true grammatical/rhetorical parallelism? | Arbitrary truncation breaking meaning or syntactic context. |

---

## 5. Structured AI Review Output & Audit Record

Every AI job persists an **immutable row** in `ai_review_reports`:
- `report_id`, `map_version_id`, `stage` (`proposal` | `independent_review` | `adversarial_review`)
- `provider_name`, `model_id`, `temperature`, `prompt_template_version`, `source_bundle_hash`
- `started_at`, `completed_at`, `token_usage`, `cost_estimate_usd`
- `overall_status` (`pass` | `pass_with_warnings` | `fail`)
- `issues[]`: `{ code, severity: 'critical'|'high'|'medium'|'low', target_id, description_ar, description_en, source_ref, suggested_correction }`
- `unresolved_disagreements_count` (must be `0` before founder approval)

> **Important Note on Closed Beta (`CD-12`):** Content approved via Steps 1–6 (Founder Approval without Step 6b Scholar Approval) enters `beta_published` and displays a transparent UI badge: **«نسخة تجريبية موثقة المصادر وقيد المراجعة العلمية»** (*Source-grounded beta pending scholarly certification*). Promoting to `published` strictly requires Step 6b.
