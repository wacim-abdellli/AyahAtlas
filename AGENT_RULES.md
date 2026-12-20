# AyahAtlas — Agent & Engineering Governance Rules

> **Purpose:** Enforceable rules for every AI agent, contributor, and coding session working on AyahAtlas.  
> **Last Updated:** `2026-12-20`

---

## 1. Discovery-First & Milestone Gate Policy
- **Do not write application code** until the relevant product specifications, architecture decisions, data model, and MVP scope have been approved by the founder.
- **Do not create empty speculative folders** to imply architecture is already implemented.
- **Never convert assumptions or recommendations into confirmed decisions.** Record proposals as `PD-xx` in `PROJECT_DECISIONS.md` and ask the founder when genuine business/product decisions are needed.
- Once implementation is approved, execute **every milestone** in this order:
  1. Read relevant specs → 2. State objective → 3. Identify dependencies → 4. Plan technical steps → 5. Implement a coherent working slice → 6. Run tests → 7. Inspect UI/screenshots on real/target viewports → 8. Fix defects → 9. Update docs → 10. Report completion and remaining limitations.

## 2. Quranic Content Integrity Policy (Highest Priority)
- **Never generate, paraphrase, autocomplete, or "fix" Quranic Arabic text using an LLM.**
- Canonical Quran text is **immutable and read-only** in application databases and admin UIs. Updates happen only through controlled, source-verified import scripts preserving: source name, original edition ID, source version, import date, license, verification method, and SHA-256 checksum.
- **Always use edition-aware verse identity.** Never assume Hafs Kufi `surah:ayah` numbering applies across Warsh or other riwayat.
- **Zero silent fallback:** Never substitute one riwaya's text, script/font, numbering, or recitation audio for another. If a requested resource is unavailable, communicate that explicitly.
- **Sample vs verified separation:** Early prototypes using sample data must visibly label it as sample/unverified—never present it as verified Quran content.

## 3. AI Pipeline & Scholarly Governance Policy
- Every mind map creation or modification must pass:
  1. Deterministic code validation (integrity hashes, edition IDs, full verse coverage, zero orphans, valid semantic connections).
  2. Independent cross-model AI review challenging themes, links, and religious claims.
  3. Adversarial second review comparing draft, first review, revisions, and validator results.
  4. Human founder review (`awaiting_owner_review`).
  5. Qualified scholarly review (`awaiting_qualified_review`) for substantive theological/thematic claims.
- Log the **model identifier, prompt version, source versions, timestamp, and findings** for every AI run.
- **Never auto-publish AI-generated religious content.**
- **Respect external API AI restrictions:** Never use Quran Foundation API content to train, fine-tune, or evaluate AI/ML models, and verify Terms of Service compliance before sending third-party API text to external LLM providers.

## 4. Architecture, Security & Code Quality Policy
- **Zero hardcoded UI strings** in components; route all copy through the i18n layer (`ar` primary with full RTL; `en` and `fr` ready).
- **Use RTL-safe logical layout properties** (`start`/`end`, `marginStart`/`marginEnd`, directional icon mirroring)—avoid hardcoded `left`/`right`.
- **Zero secrets in mobile or client bundles.** Keep API keys, OAuth client secrets, and AI provider credentials strictly server-side.
- **Least privilege & RLS:** Protect user data, drafts, and admin workflows with PostgreSQL Row-Level Security and explicit role checks.
- **Privacy & children:** No ads, no behavioral tracking SDKs, Guest-first local usage, and no microphone activation or audio recording without explicit user action and informed consent.
- **No fake production behavior:** Do not leave mock auth, disconnected buttons, or stubbed backend calls inside production milestones.
- **Repository hygiene:** Never commit raw licensed Quran API dumps or unverified bulk audio files into a public Git repository.

## 5. Verification & Design Quality Bar
- A screen compiling or loading is **not** completion. Verify:
  - Content integrity tests (source comparison, checksums, edition coverage, alignment spans, audio pairing).
  - Functional tests (onboarding, riwaya switching, mind-map gestures, audio looping, recall, FSRS scheduling, offline/sync).
  - Visual & UX checks (Arabic Uthmani diacritic accuracy, RTL mirroring, small phones / large phones / tablets, light & dark contrast, touch targets, empty/loading/error states).
  - Engineering tests (unit, integration, DB/RLS, API, security, performance).

## 6. Living Documentation Policy
- Keep [PROJECT_DECISIONS.md](PROJECT_DECISIONS.md), [OPEN_QUESTIONS.md](OPEN_QUESTIONS.md), and [RISKS.md](RISKS.md) updated whenever evidence or founder answers change a decision or risk status.
- Maintain working documentation in English and prepare the final formal **Cahier des Charges** professionally in French.
