# Governance — The Rules of the Knowledge System

## Purpose
Defines the **laws** that keep EKOS trustworthy: what may be edited, what must
never be, how to decide which documents to update, and how to keep a single
source of truth. Every other document obeys this one.

## When to Update
Mutable. Update GOVERNANCE only when the *rules themselves* change (a new
document class is added, a policy is amended). Changing a rule is itself a
DECISION — record it in DECISIONS.md and append the rationale.

## When NOT to Update
Do not put project state, decisions, or history here. This document contains
rules only — never data.

---

## Law 1 — Single Source of Truth (SSOT)
Every fact lives in **exactly one** document. If two documents would state the
same fact, one of them is wrong. Link to the owner instead of copying.
- Current health → STATUS (nowhere else).
- Why a choice was made → DECISIONS (nowhere else).
- A permanent rule → MEMORY (nowhere else).
**Why:** duplicated facts drift out of sync; the reader can no longer tell
which copy is authoritative. One owner = zero ambiguity.

## Law 2 — History Is Sacred
Append-only documents (HISTORY, DECISIONS, LESSONS_LEARNED, CHANGELOG) are
**never** edited or deleted. To correct them, append a new entry that
supersedes the old and cross-references it.
**Why:** if the record of *why* or *what happened* can be rewritten, the
project can no longer learn from or audit itself. History that can change is
not history.

## Law 3 — Rewrite Only Present-Truth Documents
STATUS and README describe a single current truth and are **rewritten in
place**. Their prior versions live in git, not inline.
**Why:** keeping stale snapshots inline creates ambiguity about which is
current. Present-truth docs must show exactly one present.
**Note on AI_HANDOFF:** it is append-only (Law 2), NOT rewrite. Each session
appends a new handoff block. The newest block is the current resume point, but
the full evolution of thinking is preserved for future assistants. See
DEVELOPMENT_PLAYBOOK "Session Lifecycle" and AI_HANDOFF's own header.

## Law 4 — Mutable Registers Mark, Never Delete
MEMORY, ROADMAP, ISSUE_TRACKER, TEST_PLAN, RISK_REGISTER, GOVERNANCE, and
DEVELOPMENT_PLAYBOOK are living registers. Entries change **status**
(Resolved / Retired / Superseded / Done) but are not silently removed.
**Why:** a register that deletes closed items loses the ability to explain how
the present came to be, while an append log would bloat. Marking is the
balance.

## Law 5 — Documentation Must Reflect Reality
No task is "done" until the documents that its DIA (below) flags are updated in
the **same** session. Code and docs ship together.
**Why:** documentation that lags reality is worse than none — it actively
misleads the next reader.

---

## Lifecycle Classification (authoritative)

| Class | Documents | Rule |
|---|---|---|
| Append | AI_HANDOFF, HISTORY, DECISIONS, LESSONS_LEARNED, CHANGELOG | Add only; never edit/delete |
| Rewrite | STATUS, README | Replace in place; git holds history |
| Mutable | GOVERNANCE, DEVELOPMENT_PLAYBOOK, DOCUMENTATION_MATRIX, MEMORY, ROADMAP, ISSUE_TRACKER, TEST_PLAN, RISK_REGISTER | Edit entries; mark status; don't delete |

## Ownership Matrix

| Document | Human | AI | Notes |
|---|---|---|---|
| README | ✔ | ✔ | Structural changes reviewed by a human |
| GOVERNANCE | ✔ | propose | AI proposes; human ratifies rule changes |
| DEVELOPMENT_PLAYBOOK | ✔ | propose | Human-led process ownership |
| DOCUMENTATION_MATRIX | ✔ | ✔ | Update when the doc system changes |
| AI_HANDOFF | ✔ | ✔ | Appended (new block) by whoever ends the session |
| STATUS | ✔ | ✔ | |
| ROADMAP | ✔ | propose | Priorities are a human/product call |
| DECISIONS | ✔ | ✔ | |
| HISTORY | ✔ | ✔ | |
| ISSUE_TRACKER | ✔ | ✔ | |
| CHANGELOG | ✔ | ✔ | Release owner confirms |
| MEMORY | ✔ | ✔ | Promotions reviewed for durability |
| TEST_PLAN | ✔ | ✔ | |
| RISK_REGISTER | ✔ | ✔ | |
| LESSONS_LEARNED | ✔ | ✔ | |

---

## Documentation Impact Analysis (DIA) — MANDATORY
Before ANY engineering task is considered complete, determine which documents
must change. Run this checklist every session:

| # | If this happened... | Update | Why it exists |
|---|---|---|---|
| 1 | Any work at all | HISTORY (append) | The permanent record of the session |
| 2 | Any work at all | AI_HANDOFF (append) | The next person/AI must know where to resume |
| 3 | Progress / CI / blocker changed | STATUS | Keeps the health snapshot honest |
| 4 | A non-obvious choice was made | DECISIONS (append) | Preserves rationale so it isn't re-litigated |
| 5 | A defect was found/fixed/deferred | ISSUE_TRACKER | Tracks real work items and root causes |
| 6 | User-visible behavior shipped | CHANGELOG (append) | The external, released record |
| 7 | A durable rule/convention emerged | MEMORY | Distilled must-knows stay current |
| 8 | Testing strategy/coverage changed | TEST_PLAN | Quality posture stays accurate |
| 9 | A risk appeared/mitigated/realized | RISK_REGISTER | Future problems tracked before they hurt |
| 10 | Reality surprised you / a postmortem | LESSONS_LEARNED (append) | We stop repeating mistakes |
| 11 | Priorities changed | ROADMAP | Future direction stays true |
| 12 | A document was added/removed/reclassified | README + DOCUMENTATION_MATRIX | The map and event->doc matrix stay accurate |
| 13 | Implementation introduced/changed an engineering standard (security, API, testing, observability, etc.) | `docs/engineering/<area>` | The technical quality bar stays enforceable, not just aspirational |

**Always-on rule:** items 1 and 2 fire every session. Everything else is
conditional. If nothing else applies, that is a valid outcome — do not
manufacture updates (noise is a cost).

**Note on item 13:** `docs/engineering/` is a separate, sibling standards
package generated by `scaffold-engineering-docs.sh` (see DEVELOPMENT_PLAYBOOK
"Relevant Engineering Standards"). It is governed by the same lifecycle classes
as this table (all its documents are Mutable), but its own event->document
matrix lives in `docs/engineering/README.md` — not duplicated here (Law 1).

---

## Append vs Rewrite — Decision Rule
Ask: *"Is this fact true only right now, or true forever once recorded?"*
- True forever once recorded (it happened / we decided / we learned / we
  shipped) → **append**.
- True only right now (present health / resume point / the map) → **rewrite**.
- A standing entry with a changing status (issue, risk, rule, plan item) →
  **mutable register** (mark status, keep the entry).

## Conflict Resolution
If code and `docs/architecture/` disagree, architecture wins — fix the code.
If two EKOS docs disagree, the one that *owns* that fact per the directory in
README wins; correct the other (or remove the duplicate under Law 1).

---

## Knowledge Lifecycle (how knowledge matures)
Knowledge is not born in its final form; it matures through stages, each owned
by a specific document. This pipeline is the backbone of the whole system and
the reason each document exists:

```
Observation  ->  Issue          ->  Decision      ->  Implementation
 (noticed)       ISSUE_TRACKER       DECISIONS          (code)
      |
      v
Testing      ->  History         ->  Lesson Learned  ->  Memory   ->  Playbook
 TEST_PLAN       HISTORY             LESSONS_LEARNED     MEMORY       DEVELOPMENT_PLAYBOOK
```

Worked example (a bug maturing into a permanent rule):
```
Bug discovered             -> ISS-021   (ISSUE_TRACKER)
Root cause / fix path chosen -> D-009     (DECISIONS)
Fix implemented            -> code       (services/...)
Regression test added      -> TEST_PLAN  (critical regression suite)
Session recorded           -> HISTORY    (append)
Insight captured           -> LL-007     (LESSONS_LEARNED, append)
Durable rule promoted      -> MEMORY     (one-line rule + link back to LL-007)
Workflow changed           -> DEVELOPMENT_PLAYBOOK
```

**Reading the pipeline:**
- Most observations stop early (a note in HISTORY, or an issue that is simply
  closed). Only durable truths travel the full length.
- Every arrow is a **hand-off between documents, never a duplication**: the
  later document *links back* to the earlier one. This is Law 1 (SSOT) applied
  over time — the story stays in the append logs (DECISIONS/HISTORY/LESSONS),
  the current rule graduates into MEMORY, and the repeatable workflow lands in
  the Playbook.
- DOCUMENTATION_MATRIX.md renders this same pipeline as an at-a-glance
  event->document table; keep the two in sync.
