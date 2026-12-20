# AyahAtlas — Information Architecture & UML Models

> **Phase:** Phase 1 Deliverable (Covers Part 20 Docs #10, #11 & #12)  
> **Last Updated:** `2026-12-20`

---

## 1. Mobile Information Architecture (5-Tab Calm Navigation)

Evaluated against Part 14.3 and RTL tab ordering (from **right to left** in Arabic):

| RTL Position | Tab (Arabic / English) | Primary Purpose | Core Sub-Screens |
| --- | --- | --- | --- |
| **1 (Rightmost)** | **الرئيسية** / *Home* | Daily calm entry point: continue last section, today's revision card, pilot Surah quick launch. | Continue Session, Notifications (P2), Offline Status Banner |
| **2** | **السور** / *Surahs* | Browse available/beta Surahs, filter by status/downloaded, search verses & themes. | Search, Surah Detail → **Mind Map Overview** → **Study Mode** / **Linear View** → Verse Sheet |
| **3** | **حفظي** / *My Memorization* | Active learning hub: saved/active Surahs, section mastery breakdown, weak transitions. | Section Detail, Memorization Session, Active Recall Exercises |
| **4** | **المراجعة** / *Revision* | FSRS revision queue: Today's Work, Upcoming 7-Day Forecast, Weak *Rabt* Bridges. | Guided Review Session, Progress History |
| **5 (Leftmost)** | **المزيد** / *Settings* | Riwaya & font switcher, complexity level, theme, offline downloads, account/sync, attribution & licenses, help/feedback. | Download Manager, Preferences, Auth/Export/Delete, Credits & Licenses, Parental Gate |

**Persistent Floating Layer:** Minimized **Docked Audio Player** bar sits cleanly above the tab bar whenever audio is active/paused mid-session (expanding into a full Audio Sheet on tap). It automatically hides when idle to keep screens uncluttered.

---

## 2. Internal Content Studio IA (Desktop Web — Next.js)

- **Dashboard:** Drafts by status, pending reviews, recent validator failures, active editions.
- **Canonical Sources & Editions** *(Read-Only Inspector)*: Verified KFGQPC editions, checksums, license registry, audio boundary audit logs, cross-edition alignments.
- **Surah Mind Map Studio:** Split-pane editor (Hierarchy/Sections/Clause Projections | Interactive `elkjs` Canvas + **Mobile Viewport Preview Simulator** | Inspector & Citations).
- **AI Pipeline & Reviews:** Trigger generation/reviews, view Step 3 deterministic validation report, Step 4 independent critique, Step 5 adversarial comparison, side-by-side version diff.
- **Publication & Audit Log:** Approval gates (`Founder Beta` / `Scholarly Certified`), immutable action history, rollback/archive controls.

---

## 3. UML Use-Case Diagram

```mermaid
flowchart LR
    Guest(["Learner (Guest / Child)"])
    AuthLearner(["Signed-In Learner"])
    Parent(["Parent / Guardian"])
    Founder(["Founder / Editor"])
    Scholar(["Qualified Scholar"])
    AISys(["AI Review Pipeline"])

    subgraph MobileApp["AyahAtlas Mobile App (iOS / Android)"]
        UC1["Select Riwaya & Complexity"]
        UC2["Explore Mind Map (Overview / Study / Linear)"]
        UC3["Listen & Loop Verified Audio"]
        UC4["Run Guided Memorization & Active Recall"]
        UC5["Complete FSRS Revision Session"]
        UC6["Manage Offline Surah Packs"]
        UC7["Sync Progress, Export / Delete Account"]
        UC8["Pass Parental Gate & Approve Cloud Account"]
    end

    subgraph Studio["AyahAtlas Content Studio (Next.js)"]
        UC9["Create Draft & Map Canonical References"]
        UC10["Generate Proposal & Multi-Model Critique"]
        UC11["Run Deterministic Integrity Validators"]
        UC12["Inspect Diff & Approve Beta Release"]
        UC13["Perform Scholarly Review & Certify Public Release"]
    end

    Guest --> UC1 & UC2 & UC3 & UC4 & UC5 & UC6
    AuthLearner --> UC1 & UC2 & UC3 & UC4 & UC5 & UC6 & UC7
    Parent --> UC8
    Founder --> UC9 & UC12
    Scholar --> UC13
    AISys --> UC10 & UC11
    UC9 -. includes .-> UC10
    UC10 -. includes .-> UC11
```

---

## 4. UML Activity Diagram — Core Learning Session Loop

```mermaid
flowchart TD
    Start(["Open Surah from Home / Library"]) --> Load["Load Active Edition Map & Check Offline Pack"]
    Load --> Overview["Mind Map Overview\n(See Main Themes & Semantic Links)"]
    Overview --> SelectSec["Select Thematic Section"]
    SelectSec --> Study["Study Mode\n(Readable KFGQPC Text + Hints + Audio)"]
    Study --> Choice{"Choose Action"}
    Choice -->|"Listen"| Audio["Play / Loop Verses (Synced Highlight)"] --> Study
    Choice -->|"Linear View"| Linear["Read Sequentially (Synced Section)"] --> Study
    Choice -->|"Practice Recall"| Hide["Progressive Hide / Cloze / Next-Verse (*Rabt*)"]
    Hide --> Eval["Compute Objective Accuracy\n(Attempts, Peeks, Errors)"]
    Eval --> Rate["Learner Self-Assesses\n(Again / Hard / Good / Easy)"]
    Rate --> Save["Save Locally to SQLite +\nUpdate FSRS Schedule + Outbox"]
    Save --> Online{"Signed In & Online?"}
    Online -->|"Yes"| Sync["Idempotent Sync to Supabase"] --> Done(["Session Summary & Next Section / Calm Close"])
    Online -->|"No"| Done
```

---

## 5. UML Sequence Diagram — Safe Riwaya Switch & Zero Silent Fallback

```mermaid
sequenceDiagram
    actor User
    participant UI as Mobile UI
    participant Domain as Edition Resolver
    participant Local as SQLite Store
    participant API as Backend Metadata

    User->>UI: Switch Riwaya (e.g., Hafs → Warsh)
    UI->>Domain: resolveEdition("warsh-nafi-madani2", surah=79)
    Domain->>Local: Check verified text, font, alignment & map
    alt Not cached locally
        Domain->>API: Fetch manifest (edition_id, version, checksum)
        API-->>Domain: Verified metadata (45 verses, Madani II)
    end
    Domain->>Domain: Verify audio edition matches exact edition_id
    alt Matching Warsh audio exists
        Domain-->>UI: Bundle Ready (Text=45, Font=KFGQPC Warsh, Audio=Verified Warsh)
    else No matching Warsh audio available
        Domain-->>UI: Partial Ready (Text=45, Map=Aligned, Audio=UNAVAILABLE_NO_FALLBACK)
        UI->>User: Explicit notice: "Warsh audio unavailable; never substituting Hafs"
    end
    UI->>User: Render edition-exact verses & aligned mastery
```

---

## 6. UML State Diagram — Mind Map Version Governance Lifecycle

```mermaid
stateDiagram-v2
    [*] --> draft : Editor creates map draft
    draft --> ai_analysis_pending : Trigger AI proposal / edit
    ai_analysis_pending --> ai_review_failed : Deterministic or AI blocker
    ai_review_failed --> draft : Revise structure / citations
    ai_analysis_pending --> awaiting_owner_review : Validators + Cross-model AI pass
    awaiting_owner_review --> draft : Founder requests changes / rejects
    awaiting_owner_review --> beta_published : Founder approves (Alpha/Beta ONLY)
    awaiting_owner_review --> awaiting_qualified_review : Submit for scholarly gate
    beta_published --> awaiting_qualified_review : Promote to scholarly certification
    awaiting_qualified_review --> draft : Scholar requests correction
    awaiting_qualified_review --> approved : Scholar approves all claims
    approved --> published : Release to public mobile app
    published --> superseded : Newer approved version replaces it
    beta_published --> archived : Withdrawn / retired
    published --> archived : Withdrawn / retired
    superseded --> [*]
    archived --> [*]
```
