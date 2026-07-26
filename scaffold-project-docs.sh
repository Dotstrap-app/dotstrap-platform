#!/usr/bin/env bash
# =============================================================================
#  Dotstrap — Engineering Knowledge Operating System (EKOS) Generator
#  File:    scaffold-project-docs.sh   (Version 2)
#  Purpose: Idempotently generate docs/project/ — a complete, self-describing
#           Engineering Knowledge Operating System designed to be the permanent
#           memory of the repository for the next decade and to scale from
#           1 to 100 engineers WITHOUT structural change.
#
#  This is NOT product documentation. It is the operating system that lets any
#  engineer or AI assistant onboard, continue work, make decisions, preserve
#  context, and maintain the repo for years without tribal knowledge.
#
#  GENERATES (15 documents, each with a SINGLE responsibility):
#    README.md               map + index of the system
#    GOVERNANCE.md           the rules: append/rewrite, impact analysis, SSOT
#    DEVELOPMENT_PLAYBOOK.md  workflows: startup, session lifecycle, updates
#    DOCUMENTATION_MATRIX.md  master event->document reference + knowledge flow
#    AI_HANDOFF.md           the resume baton — append-only session log
#    STATUS.md               present health snapshot
#    ROADMAP.md              future direction + priority order
#    DECISIONS.md            point-in-time decisions + rationale (append)
#    HISTORY.md              session journal (append)
#    ISSUE_TRACKER.md        current work items (bugs/debt/limitations)
#    CHANGELOG.md            user-facing released changes (append/release)
#    MEMORY.md               distilled current conventions/constraints
#    TEST_PLAN.md            testing strategy + coverage posture
#    RISK_REGISTER.md        future possible problems
#    LESSONS_LEARNED.md      retrospective insights from real events (append)
#
#  LIFECYCLE CLASSES:
#    Append  : AI_HANDOFF, HISTORY, DECISIONS, LESSONS_LEARNED, CHANGELOG
#    Rewrite : STATUS, README
#    Mutable : GOVERNANCE, DEVELOPMENT_PLAYBOOK, DOCUMENTATION_MATRIX,
#              MEMORY, ROADMAP, ISSUE_TRACKER, TEST_PLAN, RISK_REGISTER
#
#  RULES HONORED (same safety contract as scaffold.sh):
#    * Idempotent      — safe to re-run; existing files are skipped.
#    * Never overwrites — without --force (and --force still prompts unless --yes).
#    * Dry-run support  — preview with no writes.
#    * Every file is immediately usable: real content + real examples.
#
#  USAGE:
#    ./scaffold-project-docs.sh [--force] [--yes] [--dry-run] [--help]
# =============================================================================

set -euo pipefail

readonly SCRIPT_VERSION="2.2.0"
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly ROOT_DIR
readonly DOCS_DIR="$ROOT_DIR/docs/project"

FORCE=0
ASSUME_YES=0
DRY_RUN=0
FILES_CREATED=0
FILES_SKIPPED=0
FILES_OVERWRITTEN=0
DIRS_CREATED=0

usage() {
  sed -n '2,45p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
  exit 0
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --force)   FORCE=1 ;;
    --yes|-y)  ASSUME_YES=1 ;;
    --dry-run) DRY_RUN=1 ;;
    --help|-h) usage ;;
    *) echo "Unknown flag: $1 (use --help)"; exit 2 ;;
  esac
  shift
done

if [[ -t 1 ]]; then
  C_RESET="\033[0m"; C_DIM="\033[2m"; C_GREEN="\033[32m"; C_YELLOW="\033[33m"
  C_BLUE="\033[34m"; C_RED="\033[31m"; C_BOLD="\033[1m"
else
  C_RESET=""; C_DIM=""; C_GREEN=""; C_YELLOW=""; C_BLUE=""; C_RED=""; C_BOLD=""
fi

log()  { printf "%b\n" "${C_DIM}-${C_RESET} $*"; }
info() { printf "%b\n" "${C_BLUE}i${C_RESET} $*"; }
ok()   { printf "%b\n" "${C_GREEN}v${C_RESET} $*"; }
warn() { printf "%b\n" "${C_YELLOW}!${C_RESET} $*"; }
err()  { printf "%b\n" "${C_RED}x${C_RESET} $*" >&2; }
hdr()  { printf "\n%b\n" "${C_BOLD}${C_BLUE}== $* ==${C_RESET}"; }

ensure_dir() {
  local d="$1"
  if [[ -d "$d" ]]; then return 0; fi
  if [[ $DRY_RUN -eq 1 ]]; then log "[dry-run] mkdir -p $d"; return 0; fi
  mkdir -p "$d"
  DIRS_CREATED=$((DIRS_CREATED + 1))
}

confirm_overwrite() {
  local path="$1"
  [[ $ASSUME_YES -eq 1 ]] && return 0
  printf "%b" "${C_YELLOW}?${C_RESET} '$path' exists. Overwrite? [y/N] "
  read -r reply </dev/tty || reply="n"
  [[ "$reply" =~ ^[Yy]$ ]]
}

# write_file <path>  (content read from stdin heredoc)
write_file() {
  local path="$1"
  local dir; dir="$(dirname "$path")"
  ensure_dir "$dir"

  if [[ -f "$path" ]]; then
    if [[ $FORCE -eq 1 ]] && confirm_overwrite "$path"; then
      if [[ $DRY_RUN -eq 1 ]]; then log "[dry-run] overwrite $path"; cat >/dev/null; return 0; fi
      cat > "$path"
      FILES_OVERWRITTEN=$((FILES_OVERWRITTEN + 1))
      warn "overwrote $path"
    else
      cat >/dev/null
      FILES_SKIPPED=$((FILES_SKIPPED + 1))
      log "skip (exists) $path"
    fi
    return 0
  fi

  if [[ $DRY_RUN -eq 1 ]]; then log "[dry-run] create $path"; cat >/dev/null; return 0; fi
  cat > "$path"
  FILES_CREATED=$((FILES_CREATED + 1))
  ok "created $path"
}

# ============================================================================
#  1. README.md — the map
# ============================================================================
gen_readme() {
  write_file "$DOCS_DIR/README.md" <<'EOF'
# Dotstrap — Engineering Knowledge Operating System (EKOS)

## Purpose
This folder (`docs/project/`) is the **living memory** of the Dotstrap
repository. It exists so that **any engineer or AI assistant can understand the
entire project, continue anyone's work, and maintain the system for years —
without tribal knowledge and without reading months of git history**.

`docs/architecture/` and `docs/execution/` are **frozen** (the law and the
build sequence). This folder is the **living layer** on top of them.

A sibling folder, `docs/engineering/` (generated by
`scaffold-engineering-docs.sh`), holds the **technical standards package** —
concrete, checklist-grade rules for security, testing, observability, APIs,
client behavior, etc. It answers *how software must be built*; EKOS answers
*how work and knowledge flow*. It is a complementary layer, not a 15th EKOS
document — see GOVERNANCE "Law 1" and DEVELOPMENT_PLAYBOOK "Relevant
Engineering Standards" for how the two interact.

## The One-Paragraph Model
Git tells you *what changed in code*. EKOS tells you *what is true now*
(STATUS), *where we resume* (AI_HANDOFF), *why we chose things* (DECISIONS),
*what happened each session* (HISTORY), *what we must always know* (MEMORY),
*what we learned the hard way* (LESSONS_LEARNED), *what might go wrong*
(RISK_REGISTER), *what's broken* (ISSUE_TRACKER), *how we test* (TEST_PLAN),
*where we're going* (ROADMAP), *what shipped* (CHANGELOG) — all bound by the
*rules* (GOVERNANCE) and *workflows* (DEVELOPMENT_PLAYBOOK).

## Document Directory

| Document | Owns (single responsibility) | Lifecycle | Answers |
|---|---|---|---|
| README.md | Map + index of the system | Rewrite | What is all this? |
| GOVERNANCE.md | The rules that bind every doc | Mutable | What are the rules? |
| DEVELOPMENT_PLAYBOOK.md | Workflows (startup, session, updates) | Mutable | How do I work here? |
| DOCUMENTATION_MATRIX.md | Event->document map + knowledge lifecycle | Mutable | Which docs does this work touch? |
| AI_HANDOFF.md | The resume baton — append-only session log | Append | Where do I resume, and how did thinking evolve? |
| STATUS.md | Present health snapshot | Rewrite | Where are we today? |
| ROADMAP.md | Future direction + priority order | Mutable | What's next? |
| DECISIONS.md | Decisions + rationale | Append | Why this way? |
| HISTORY.md | Session journal | Append | What happened each session? |
| ISSUE_TRACKER.md | Current bugs/debt/limitations | Mutable | What's broken/pending? |
| CHANGELOG.md | User-facing released changes | Append/Release | What shipped to users? |
| MEMORY.md | Distilled current conventions | Mutable | What must I always know? |
| TEST_PLAN.md | Testing strategy + coverage | Mutable | What testing is expected? |
| RISK_REGISTER.md | Future possible problems | Mutable | What might go wrong? |
| LESSONS_LEARNED.md | Retrospective insights | Append | What did we learn the hard way? |

## Dependency Graph (read top-down; docs may only depend upward)
```
docs/architecture/ (frozen law)  →  docs/execution/ (frozen sequence)  →  docs/engineering/ (mutable standards)
        ↓
README → GOVERNANCE → DEVELOPMENT_PLAYBOOK → DOCUMENTATION_MATRIX → MEMORY
        ↓
ROADMAP → STATUS → AI_HANDOFF → HISTORY
        ↓
DECISIONS · ISSUE_TRACKER · TEST_PLAN · RISK_REGISTER · LESSONS_LEARNED
        ↓
CHANGELOG (release projection)
```
`docs/engineering/` sits alongside architecture/execution as an input to
implementation, not inside the EKOS dependency chain itself — it is consulted
during the "Relevant Engineering Standards" step (DEVELOPMENT_PLAYBOOK), not
as part of the doc-startup order below.
Why this order: knowledge flows from immutable law → rules → workflow →
distilled must-knows → plans → present → resume-point → history → derived
records. No document requires anything *below* it, so you can always start at
README and descend.

## Where do I start?
- **New AI assistant?** Read in this exact order: README → GOVERNANCE → MEMORY
  → AI_HANDOFF → STATUS → latest HISTORY → ROADMAP → relevant
  `docs/architecture/` → relevant `docs/execution/` → relevant
  `docs/engineering/` standards → then implement. See AI_HANDOFF.md and
  DEVELOPMENT_PLAYBOOK.md ("AI Startup Workflow") for why the order matters.
- **New engineer?** Follow DEVELOPMENT_PLAYBOOK.md ("Engineer Startup
  Workflow") — a minute-by-minute onboarding path.
- **Continuing work?** Open AI_HANDOFF.md. It is the baton.

## The Two Laws (full text in GOVERNANCE.md)
1. **Single Source of Truth** — every fact lives in exactly one document.
   Never duplicate; link instead.
2. **History is sacred** — append-only documents are never edited or deleted.

## When THIS file updates
Rewrite README.md only when a document is added to or removed from the system,
or the dependency graph changes. It is otherwise stable.

## Last Updated
2026-07-26 — v2.2: noted `docs/engineering/` as a complementary standards layer.
EOF
}

# ============================================================================
#  2. GOVERNANCE.md — the rules
# ============================================================================
gen_governance() {
  write_file "$DOCS_DIR/GOVERNANCE.md" <<'EOF'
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
EOF
}

# ============================================================================
#  3. DEVELOPMENT_PLAYBOOK.md — the workflows
# ============================================================================
gen_playbook() {
  write_file "$DOCS_DIR/DEVELOPMENT_PLAYBOOK.md" <<'EOF'
# Development Playbook — How Work Is Done

## Purpose
The operational manual: how engineers and AI assistants **start up, run a
session, and update documentation**. GOVERNANCE defines the rules; this
document applies them as repeatable workflows.

## When to Update
Mutable. Update when a workflow changes (new startup step, new session ritual).
Do not store project state here — workflows only.

---

## AI Startup Workflow (fixed order)
1. **README** — the map. Without it you cannot locate anything.
2. **GOVERNANCE** — the laws. Read before writing so you don't corrupt
   append-only files.
3. **MEMORY** — permanent constraints (frozen architecture, "never do" list).
   Read before acting so you don't violate a hard rule.
4. **AI_HANDOFF** — the baton: the exact resume point and next action.
5. **STATUS** — confirm current health and blockers.
6. **HISTORY (latest 1–3 entries)** — reconstruct recent narrative.
7. **ROADMAP** — what's next.
8. **Relevant Architecture** (`docs/architecture/`) — only the ADRs/sections
   that bear on today's task.
9. **Relevant Execution** (`docs/execution/`) — only the phase/module section
   that bears on today's task.
10. **Relevant Engineering Standards** (`docs/engineering/`) — only the
    standards documents that bear on today's task (e.g. building auth? read
    SECURITY.md; building offline sync in the app? read CLIENT_STANDARDS.md).
    See `docs/engineering/README.md` for its own task→document map.
11. **On demand** — DECISIONS, ISSUE_TRACKER, TEST_PLAN, RISK_REGISTER,
    LESSONS_LEARNED as the task requires.

**Why the order is fixed:** MEMORY before AI_HANDOFF guarantees you know the
constraints before you act on a resume point. HANDOFF before HISTORY saves
context — the baton already distills the salient thread. Architecture and
Execution come before Engineering Standards because the standards apply *the
rules of the frozen design*, not the other way around. Standards come last,
immediately before implementation, so they are read fresh — not from memory —
for the specific task at hand. Reversing any step risks acting unsafely or
wasting the context window.
**Why "relevant" and not "all":** reading every engineering standard for every
task would make the workflow heavier than EKOS itself. Scope reading to the
area being touched — the same discipline AI_HANDOFF's guardrails already model.

## Engineer Startup Workflow (minute-by-minute)
- **0–5 min** — README: understand the doc system.
- **5–15 min** — MEMORY: absorb non-negotiable rules + tech stack.
- **15–25 min** — GOVERNANCE + this Playbook: how work is done and documented.
- **25–35 min** — STATUS + ROADMAP: where we are, what's next.
- **35–45 min** — latest HISTORY + AI_HANDOFF: what just happened.
- **45–55 min** — ISSUE_TRACKER + RISK_REGISTER: choose a task aligned to
  priorities.
- **55+ min** — open the relevant `docs/architecture/` section, the relevant
  `docs/execution/` phase, and the relevant `docs/engineering/` standards for
  the chosen area, then start coding.

---

## Session Lifecycle
```
Start → Read docs → Understand → Plan → Relevant Architecture/Execution/
Engineering Standards → Implement → Test → Update docs (DIA) → Commit → Done
```
1. **Start** — open AI_HANDOFF; note the declared next action.
2. **Read docs** — follow the startup workflow above (as needed for the task).
3. **Understand** — restate the goal in one sentence; confirm it matches
   ROADMAP priorities.
4. **Plan** — list the concrete steps; identify likely doc impacts up front,
   including which `docs/engineering/` standards apply.
5. **Implement** — write code within frozen architecture, following the
   relevant engineering standards; obey MEMORY rules.
6. **Test** — per TEST_PLAN; add a regression test for any bug fixed.
7. **Update docs (DIA)** — run the GOVERNANCE DIA checklist. Always append
   HISTORY and append a new AI_HANDOFF session block; update the rest
   conditionally (including `docs/engineering/<area>` if a standard changed —
   DIA item 13).
8. **Commit** — Conventional Commits (see MEMORY "Commit Style").
9. **Done** — AI_HANDOFF now points cleanly at the next action.

## Document Update Workflow (order matters)
When multiple docs are impacted, update in this order so cross-references
resolve:
1. ISSUE_TRACKER / RISK_REGISTER (record the concrete items).
2. DECISIONS (record any rationale referenced elsewhere).
3. LESSONS_LEARNED (record insights).
4. MEMORY (promote any durable rule).
5. TEST_PLAN (reflect coverage changes).
6. STATUS (recompute the snapshot).
7. ROADMAP (only if priorities moved).
8. CHANGELOG (only if user-visible).
9. HISTORY (append the session, citing the IDs created above).
10. AI_HANDOFF (append the new session block last, pointing at the next action).

**Why HISTORY is second-to-last:** it references the IDs (ISS-, D-, LL-, R-)
created earlier in the session, so those must exist first. **Why AI_HANDOFF is
last:** its newest block summarizes the fully-updated state and the exact next
action.

## Definition of Done (per task)
- Code within frozen architecture; MEMORY rules obeyed.
- Tests added/passing (regression test for any bug).
- DIA run; all flagged docs updated this session.
- HISTORY appended; AI_HANDOFF session block appended.
- Conventional commit made.

## End-of-Session Checklist (mandatory — the pre-landing checklist)
Run top to bottom before declaring a session complete. Treat it like a pilot's
pre-landing checklist: every item is verified explicitly, even when the honest
answer is "N/A".
1.  Code completed (or explicitly parked with a note)?
2.  Tests executed and passing?
3.  Commit ready (Conventional Commit message drafted)?
4.  Documentation Impact Analysis completed (GOVERNANCE DIA)?
5.  Impacted documents updated?
6.  Cross-references verified (every cited ID resolves)?
7.  IDs assigned (ISS-, D-, LL-, R-) for any new items?
8.  AI_HANDOFF session block appended (resume point + exact next action)?
9.  HISTORY appended (session entry citing the IDs above)?
10. Lessons captured (LESSONS_LEARNED) if reality surprised us?
11. Memory promoted (durable rule moved into MEMORY) if one emerged?
12. Status refreshed (STATUS) if health/progress moved?
13. Roadmap reviewed (ROADMAP) if priorities changed?
14. Risks reviewed (RISK_REGISTER) — any new/mitigated/realized?
15. Session complete — state the single next action for the next session.

Items 8 and 9 are never optional. See the GOVERNANCE "Knowledge Lifecycle" for
why items 10–11 (lesson -> memory) form a promotion pipeline, not duplication.

## Anti-Patterns (do not do)
- Updating CHANGELOG for internal-only work.
- Rewriting an append-only doc to "clean it up."
- Duplicating a fact into a second document instead of linking.
- Ending a session without appending an AI_HANDOFF block.
EOF
}

# ============================================================================
#  4. DOCUMENTATION_MATRIX.md — master event->document reference
# ============================================================================
gen_documentation_matrix() {
  write_file "$DOCS_DIR/DOCUMENTATION_MATRIX.md" <<'EOF'
# Documentation Matrix — The Master Reference

## Purpose
The at-a-glance answer to "I just did X — which documents must I touch?" It maps
every common **engineering event** to the documents it affects, and renders the
knowledge lifecycle as a single picture. It is the operational companion to the
GOVERNANCE "Documentation Impact Analysis (DIA)".

## What belongs ONLY here
The event->document mapping table and the knowledge-flow diagram.

## What must NEVER be here
The *rules* themselves → GOVERNANCE. The *workflows* → DEVELOPMENT_PLAYBOOK.
This is a lookup surface, not a source of policy.

## When to Update
Mutable. Update whenever a document is added, removed, or reclassified, or when
a new class of event needs a row. Keep it in sync with GOVERNANCE's DIA table.

## Relationship to docs/engineering/
`docs/engineering/` (the technical standards package, see MEMORY "Reusable
Knowledge" and DEVELOPMENT_PLAYBOOK "Relevant Engineering Standards") is a
sibling package with its **own** event->document matrix in
`docs/engineering/README.md`. This matrix only tracks the single `ENG` column
as a pointer — it does not duplicate that package's internal table (Law 1).

## How to Use
1. Identify the event you just performed (left column).
2. Update **every** ticked document in that row — in the order given by
   DEVELOPMENT_PLAYBOOK "Document Update Workflow".
3. HISTORY and AI_HANDOFF are ticked on every row: they are always required.
4. If `ENG` is ticked, open `docs/engineering/README.md` to find the specific
   standard document to update.

---

## Event -> Document Matrix
Legend: check = update required · blank = not required · (rel) = only if user-visible · (o) = only if that dimension applies.

| Event | HIST | HAND | STAT | ISSUE | DEC | TEST | LESS | MEM | RISK | ROAD | CHANGE | ENG | README+MATRIX |
|---|:--:|:--:|:--:|:--:|:--:|:--:|:--:|:--:|:--:|:--:|:--:|:--:|:--:|
| Bug discovered | x | x | x | x | | | | | | | | | |
| Bug fixed | x | x | x | x | | x | (o) | | | | (rel) | | |
| Feature completed (user-visible) | x | x | x | x | | x | | | | x | x | | |
| Internal refactor | x | x | x | | (o) | (o) | | | | | | | |
| Architecture change (ADR) | x | x | x | | x | | | x | (o) | x | | (o) | |
| New convention/rule emerged | x | x | | | x | | x | x | | | | (o) | |
| Test strategy/coverage changed | x | x | | | | x | | | | | | (o) | |
| New risk identified | x | x | | | | | | | x | | | | |
| Risk mitigated | x | x | x | | (o) | | | | x | | | | |
| Risk realized | x | x | x | x | | | x | | x | | | | |
| Incident / postmortem | x | x | x | x | (o) | (o) | x | (o) | (o) | | (rel) | (o) | |
| Priorities changed | x | x | | | (o) | | | | | x | | | |
| Release cut | x | x | x | | | | | | | x | x | | |
| Engineering standard created/changed | x | x | | | (o) | | | | | | | x | |
| Doc added/removed/reclassified | x | x | | | x | | | | | | | | x |

Column key: HIST=HISTORY, HAND=AI_HANDOFF, STAT=STATUS, ISSUE=ISSUE_TRACKER,
DEC=DECISIONS, TEST=TEST_PLAN, LESS=LESSONS_LEARNED, MEM=MEMORY,
RISK=RISK_REGISTER, ROAD=ROADMAP, CHANGE=CHANGELOG, ENG=docs/engineering/<area>
(sibling package, see above), README+MATRIX=this file+README.
`(o)` = update only if that specific dimension changed; `(rel)` = only at release.

---

## Knowledge Lifecycle (the maturity pipeline)
Knowledge matures through stages; each stage is owned by one document. This is
the canonical picture (GOVERNANCE holds the authoritative prose version):

```
Observation
     v
Issue            -> ISSUE_TRACKER (ISS-XXX)
     v
Decision         -> DECISIONS (D-XXX)
     v
Implementation   -> code
     v
Testing          -> TEST_PLAN (regression suite)
     v
History          -> HISTORY (append)
     v
Lesson Learned   -> LESSONS_LEARNED (LL-XXX, append)
     v
Memory           -> MEMORY (durable rule, links back to LL-XXX)
     v
Playbook         -> DEVELOPMENT_PLAYBOOK (workflow updated)
```

Worked example:
```
Bug discovered   -> ISS-021
Decision made    -> D-009
Fix implemented  -> regression test added (TEST_PLAN)
History updated  -> HISTORY
Lesson learned   -> LL-007
Permanent rule   -> MEMORY
Workflow updated -> DEVELOPMENT_PLAYBOOK
```

Each step is a hand-off, never a copy: later documents link back to earlier IDs
(Law 1, SSOT). Most knowledge stops early; only durable truths reach MEMORY and
the Playbook.
EOF
}

# ============================================================================
#  5. AI_HANDOFF.md — the baton
# ============================================================================
gen_ai_handoff() {
  write_file "$DOCS_DIR/AI_HANDOFF.md" <<'EOF'
# AI Handoff — The Resume Baton (Append-Only Session Log)

## Purpose
The continuous log of working context, one block per session. It lets a
brand-new AI assistant (or a returning engineer) not only resume exactly where
the last session stopped, but also **see how the thinking evolved** to get
there — **without asking the user anything**. This is the most important file
for continuity.

## The current baton
**The LAST block in this file is the live resume point.** Read it first, then
skim upward for the trajectory. Older blocks are never edited — they are the
evolution of thought.

## What belongs in each block
The live mental model at that moment: objective, what was completed, current
thinking, remaining work, open questions, the exact next action, and explicit
"do NOT do X yet" guardrails.

## What must NEVER be here
- Full session narrative / files-touched lists → that is HISTORY (append).
- Health metrics/percentages → that is STATUS.
- Rationale for decisions → that is DECISIONS.
Keep each block a *forward-looking baton*, not a report.

## Lifecycle — APPEND ONLY
Append a NEW block at the END of **every** session. NEVER edit or delete a
previous block. (Changed from rewrite → append; see DECISIONS D-005 and the
GOVERNANCE "Knowledge Lifecycle".) Its purpose is to preserve the *evolution of
reasoning*, which git diffs of a rewritten file cannot convey at a glance.

## When to update
Always, at the end of a session. Optionally add a fresh block at the start if
you re-scope significantly.

---

## Block Format
```
## Session NNN — YYYY-MM-DD
- By: <human | AI-assisted>
- One-line state: <where we are in a sentence>
**Objective** / **Completed** / **Current thinking** / **Remaining work**
**Open questions** / **Next exact task** / **Guardrails** / **References**
```

---

## Session 003 — 2026-07-24
- By: AI-assisted
- One-line state: Monorepo skeleton generator created.
**Objective** Produce the engineering monorepo skeleton via one idempotent script.
**Completed** `scaffold.sh` generating root config, `.github/`, `scripts/`,
`contracts/`, `infra/`, `packages/`, 3 deployables + 14 modules, `apps/`.
**Current thinking** Generator-first is the right pattern; the same idempotent
`write_file` approach should drive documentation too.
**Remaining work** No governance/knowledge docs yet.
**Open questions** How should project knowledge be structured for AI continuation?
**Next exact task** Design a project-docs generator.
**Guardrails** Do not hand-create files; everything through a generator.
**References** HISTORY Session 3.

## Session 005 — 2026-07-26
- By: AI-assisted
- One-line state: EKOS v2 (14-doc) documentation system designed + generated.
**Objective** Turn ad-hoc docs into a real Engineering Knowledge Operating System.
**Completed** `scaffold-project-docs.sh` v2 generating 14 governed documents
with explicit lifecycles, dependency graph, and workflows.
**Current thinking** Overlaps (STATUS/HANDOFF/HISTORY; DECISIONS/LESSONS/MEMORY;
ISSUE/RISK) resolved by assigning each knowledge-decay type to one document.
**Remaining work** AI_HANDOFF still classified as rewrite; no event->doc matrix;
DIA not yet a hard end-of-session checklist.
**Open questions** Should the handoff preserve evolution of thought, not just
latest state?
**Next exact task** Review the framework for gaps before writing Phase 0 code.
**Guardrails** Do not edit frozen `docs/architecture/` or `docs/execution/`.
**References** HISTORY Session 5; DECISIONS D-004.

## Session 006 — 2026-07-26
- By: AI-assisted
- One-line state: EKOS refined to v2.1; framework ready, Phase 0 not started.
**Objective** Apply review feedback: append-only handoff, a documentation
matrix, a formal knowledge lifecycle, and a hard end-of-session checklist.
**Completed** AI_HANDOFF reclassified to append-only (this block is proof);
added DOCUMENTATION_MATRIX.md; added the Knowledge Lifecycle to GOVERNANCE; added
the 15-step End-of-Session Checklist to DEVELOPMENT_PLAYBOOK; recorded D-005.
**Current thinking** The system now captures *how knowledge matures*, not just
where it lives. It is ready to support real engineering.
**Remaining work** No product code yet; Phase 0 (emulators + platform-substrate)
is untouched.
**Open questions** Pin the unit-test framework (Vitest?) — ISS-002. Ship a
native `scaffold.ps1` twin for Windows?
**Next exact task** Run `./scaffold-project-docs.sh` to materialize
`docs/project/`, then begin **Phase 0**: stand up emulators
(`infra/emulators/firebase.json`) and implement `packages/platform-substrate`
(repository → tenancy → outbox → eventbus).
**Guardrails**
- Do NOT call any AI SDK outside `services/ai-gateway` (MEMORY "Things Never To Do").
- Do NOT deploy `conversation-engine` publicly — abuse controls launch-blocking
  and unbuilt (RISK_REGISTER R-003).
- Do NOT edit frozen `docs/architecture/` or `docs/execution/`.
**References** HISTORY Session 6; DECISIONS D-005; LESSONS_LEARNED LL-001/LL-002.

## Session 007 — 2026-07-26
- By: AI-assisted
- One-line state: Engineering Readiness Review complete; docs/engineering/
  standards package designed (11 docs) and its generator created; EKOS
  untouched structurally.
**Objective** Determine engineering-standards gaps before Phase 0 and land
them without redesigning EKOS.
**Completed** Two-phase review (Engineering Readiness + EKOS Integration);
adopted consolidation to ~11 standards docs with EKOS-style metadata headers;
D-006 recorded; `scaffold-project-docs.sh` v2.2 references the new package
additively (README/GOVERNANCE/PLAYBOOK/MEMORY/DOCUMENTATION_MATRIX); created
`scaffold-engineering-docs.sh`.
**Current thinking** EKOS remains the process/knowledge layer;
`docs/engineering/` is the technical-standards layer. Keeping them separate
preserves Law 1 (SSOT) and matches the same separation already used for
architecture/execution/project.
**Remaining work** Neither generator has been *run* yet — `docs/project/` and
`docs/engineering/` do not exist on disk. No product code written.
**Open questions** Pin the unit-test framework (Vitest?) — ISS-002. Which of
the Top 20 gaps (CI/CD, secrets scanning, observability, tenant-isolation
test) start in parallel with the very first platform-substrate commit?
**Next exact task** Run `./scaffold-project-docs.sh` and
`./scaffold-engineering-docs.sh`, then begin **Phase 0** with CI/CD, secrets
scanning, observability, and the tenant-isolation test wired in from the first
commit — per the Engineering Readiness Review's Go/No-Go conditions.
**Guardrails**
- Do NOT call any AI SDK outside `services/ai-gateway`.
- Do NOT deploy `conversation-engine` publicly until abuse controls are built
  and load-tested (RISK_REGISTER R-003).
- Do NOT edit frozen `docs/architecture/` or `docs/execution/`.
- Do NOT expand `docs/engineering/` back out to 20+ narrow files — the
  consolidation to ~11 was a deliberate, reviewed decision (D-006).
**References** HISTORY Session 7; DECISIONS D-006.

---
_Append the next session as `## Session 008 — ...` below. Never edit blocks above._
EOF
}

# ============================================================================
#  5. STATUS.md — present snapshot
# ============================================================================
gen_status() {
  write_file "$DOCS_DIR/STATUS.md" <<'EOF'
# Project Status

## Purpose
The **present health snapshot**. Answers "Where are we today?" A single current
truth, rewritten in place.

## What belongs ONLY here
Current phase, progress metrics, module status, blockers, CI status, technical-
debt summary, next milestone.

## What must NEVER be here
Future plans → ROADMAP. Session narrative → HISTORY. Resume context →
AI_HANDOFF. Released changes → CHANGELOG.

## When to Update
Rewrite whenever progress, CI, blockers, or milestone targets change (typically
every session that changes anything).

---

## Overall Progress
| Metric | Value |
|---|---|
| Engineering phase | Phase 0 — Foundations (skeleton only) |
| Deployables scaffolded | 3 / 3 (core, ai-gateway, conversation-engine) |
| Core modules scaffolded | 14 / 14 |
| Core modules implemented | 0 / 14 |
| Apps scaffolded | 2 / 2 (web, app) |
| Overall completion (rough) | ~5% (skeleton complete, no features) |

## Current Phase
Phase 0 — Foundations (`docs/execution/phases.md`): infra, emulators,
contracts, platform-substrate.

## Module Status
| Module | Area | Status | Owner |
|---|---|---|---|
| platform-substrate | packages | Not Started | PLT |
| identity | services/core | Not Started | IDN |
| organization | services/core | Not Started | CORE |
| workspace | services/core | Not Started | CORE |
| profile | services/core | Not Started | CORE |
| skill | services/core | Not Started | CORE |
| conversation | services/core | Not Started | AIE |
| workitem | services/core | Not Started | CORE |
| task | services/core | Not Started | CORE |
| notification | services/core | Not Started | CORE |
| analytics | services/core | Not Started | DATA |
| search-indexer | services/core | Not Started | DATA |
| integration | services/core | Not Started | CORE |
| billing | services/core | Not Started | CORE |
| audit | services/core | Not Started | SEC |
| ai-gateway | services | Not Started | AIE |
| conversation-engine | services | Not Started | AIE+SEC |
| web | apps | Not Started | WEB |
| app | apps | Not Started | APP |

**Legend:** Not Started · In Progress · Blocked · Done · Deprecated

## Current Blockers
| ID | Blocker | Impact | Since | Owner |
|---|---|---|---|---|
| _(none)_ | | | | |

## CI Status
| Pipeline | Status | Notes |
|---|---|---|
| CI (lint/test/validate) | Not wired | Validators are stubs (ISS-001) |
| Security scan | Not wired | gitleaks/dep-scan TODO |
| Deploy | Not wired | Manual skeleton only |

## Technical Debt Summary
| Item | Ref | Target |
|---|---|---|
| Stub validators (always pass) | ISS-001 | M0 |
| No pinned devDependencies | ISS-002 | M0 |

## Upcoming Milestone
**M0 — Foundations complete:** emulators runnable, contracts authored,
platform-substrate implemented, `services/core` boots empty, validators real.

## Last Updated
2026-07-26 — EKOS v2 generated; status baseline established.
EOF
}

# ============================================================================
#  6. ROADMAP.md — future
# ============================================================================
gen_roadmap() {
  write_file "$DOCS_DIR/ROADMAP.md" <<'EOF'
# Project Roadmap

## Purpose
Where the project is going, in priority order. Answers "What are we building
next?" Future-facing; STATUS is the present.

## What belongs ONLY here
Phases, milestones, priorities, planned/deferred features, future ideas.

## What must NEVER be here
Present state → STATUS. Why a path was chosen → DECISIONS.

## When to Update
Mutable. Update when priorities re-order, a phase completes, or scope changes.
Mark completed items done — do not delete them (they show how priorities
evolved).

---

## Phases (detail: `docs/execution/phases.md`)
| # | Phase | Status |
|---|---|---|
| 0 | Foundations (infra, contracts, platform-substrate) | In Progress |
| 1 | Core service bootstrap | Not Started |
| 2 | Surfaces shell (web + app) | Not Started |
| 3 | Audit + security scaffolding | Not Started |
| 4 | Identity | Not Started |
| 5 | Organization | Not Started |
| 6 | Workspace | Not Started |
| 7 | Profile | Not Started |
| 8 | conversation-engine (abuse controls) | Not Started |
| 9 | ai-gateway (residency routing) | Not Started |
| 10 | Skill | Not Started |
| 11 | Work Item + Task (system of record) | Not Started |
| 12 | Inbox feature (app) | Not Started |
| 13 | Notification | Not Started |
| 14 | Analytics + Search-Indexer | Not Started |
| 15 | Billing | Not Started |
| 16 | Integration | Not Started |
| 17 | Audit hardening + threat modeling | Not Started |

## Milestones
| Milestone | Definition | Target |
|---|---|---|
| M0 | Foundations complete (see STATUS) | TBD |
| M1 | `core` live in one region, empty modules | TBD |
| M2 | Identity + Organization + Workspace end-to-end | TBD |
| M3 | Anonymous conversation live, abuse controls verified | TBD |
| M4 | Work Item system of record + Inbox usable | TBD |
| M5 | Notification + Analytics live | TBD |
| M6 | Billing + Integration live | TBD |
| M7 | GA readiness: security hardening, threat models | TBD |

## Priorities (ordered)
1. Unblock local dev (Phase 0 emulators + platform-substrate).
2. Boot one deployable (`core`) cleanly end-to-end.
3. Ship anonymous conversation surface (ADR-005 critical path).
4. Ship authenticated Work Item flow (core value).
5. Everything else (notifications, analytics, billing, integrations).

## Planned Features
- [ ] Local emulator suite fully scripted.
- [ ] Tenant-scoped repository enforcing `{regionId, workspaceId}`.
- [ ] Transactional outbox + idempotent consumers.
- [ ] Public Profile SSR (JSON-LD + OpenGraph).
- [ ] Anonymous conversation widget (rate limit + bot challenge).
- [ ] Work Item lifecycle (create → assign → complete) + Timeline.

## Deferred Features
| Feature | Reason | Revisit |
|---|---|---|
| Search-Indexer | Growth, not MVP | Post-M4 |
| SBOM in CI | Deferred to Growth (Exec §15) | M1 |
| Multi-provider AI arbitration | MVP uses one provider/region | Post-M3 |

## Future Improvements
- Sprint cadence + velocity once team scales.
- Module-boundary dependency-graph visualization.
- Per-region synthetic monitoring.
EOF
}

# ============================================================================
#  7. DECISIONS.md — why (append)
# ============================================================================
gen_decisions() {
  write_file "$DOCS_DIR/DECISIONS.md" <<'EOF'
# Engineering Decisions

## Purpose
The append-only log of deliberate engineering choices and their rationale.
Answers "Why was this approach chosen?" Summaries here link to full ADRs in
`docs/architecture/adr/` when one exists.

## What belongs ONLY here
The decision, context, reasoning, alternatives, consequences — captured at the
moment of choosing.

## What must NEVER be here
Lessons from experience → LESSONS_LEARNED. Standing rules → MEMORY. Never edit
a past decision; supersede it with a new one.

## When to Update
Append immediately after any non-obvious choice, or when an ADR is accepted.

## Relationship
DECISIONS → (if it becomes a permanent rule) → promoted into MEMORY.
DECISIONS ← (if reversed) ← a new DECISIONS entry that supersedes the old.

---

## Format
```
### D-XXX — <Title>
- Date: YYYY-MM-DD
- Status: Proposed | Accepted | Superseded by D-YYY
- Related ADR: ADR-XXX (if any)
**Context** / **Decision** / **Reasoning** / **Alternatives Considered** / **Consequences**
```

---

### D-001 — Exactly three deployables
- Date: 2026-07-01
- Status: Accepted
- Related ADR: ADR-003

**Context** Choose service topology for MVP.
**Decision** Three deployables: `core` (modular monolith, 14 modules),
`ai-gateway`, `conversation-engine`.
**Reasoning** Balances operational simplicity with isolation of the public
abuse surface and AI-secret blast radius.
**Alternatives Considered** One monolith (rejected: mixes anonymous risk with
core data); microservice-per-module (rejected: excessive ops overhead).
**Consequences** Module boundaries enforced by lint, not network — requires
`scripts/validate/check-module-boundaries.mjs`.

---

### D-002 — Repository-only persistence
- Date: 2026-07-01
- Status: Accepted
- Related ADR: Engineering Principles 6/7

**Context** Guarantee tenant isolation without per-query discipline.
**Decision** All persistence via the tenant-scoped repository in
`packages/platform-substrate`; no direct datastore SDK use elsewhere.
**Reasoning** One enforcement point is testable and lint-enforceable.
**Alternatives Considered** Per-module datastore clients (rejected: no single
enforcement point; leak risk).
**Consequences** Repository bugs are platform-wide; needs strong coverage
before modules build on it.

---

### D-003 — AI access only via ai-gateway, residency-first
- Date: 2026-07-01
- Status: Accepted
- Related ADR: ADR-004

**Context** AI calls carry secrets, cost, and residency obligations.
**Decision** Only `ai-gateway` may call provider SDKs; hard residency filter
precedes cost/latency routing.
**Reasoning** Centralizes residency + secrets + budget/circuit-breaker.
**Alternatives Considered** Direct provider calls from services (rejected:
duplicated residency logic; compliance risk).
**Consequences** `ai-gateway` is a hard dependency for AI features;
min-instances>=1 (G8).

---

### D-004 — Adopt EKOS as the living documentation system
- Date: 2026-07-26
- Status: Accepted
- Related ADR: (process decision; none)

**Context** The repo needed a durable memory that scales 1→100 engineers and
supports AI continuation without tribal knowledge.
**Decision** Adopt the EKOS document system under `docs/project/`, generated by
`scaffold-project-docs.sh`, governed by GOVERNANCE.md.
**Reasoning** Assigns each knowledge-decay type to exactly one document class;
append/rewrite/mutable lifecycles keep history sacred while showing one present.
**Alternatives Considered** Single CHANGELOG + wiki (rejected: no separation of
concerns, no AI continuation baton); issues-only (rejected: loses rationale and
lessons).
**Consequences** Every session must run the DIA checklist; two docs (HISTORY,
AI_HANDOFF) update every session.

---

### D-005 — AI_HANDOFF is append-only; add matrix, lifecycle, and hard checklist
- Date: 2026-07-26
- Status: Accepted (supersedes the AI_HANDOFF lifecycle choice in D-004)
- Related ADR: (process decision; none)

**Context** Review of EKOS v2 found the handoff-as-rewrite design discarded the
evolution of reasoning, and the framework described *where* knowledge lives but
not *how* it matures or which docs a given event touches.
**Decision** (1) Reclassify AI_HANDOFF from rewrite to **append-only** — one
block per session, newest block is the live baton. (2) Add DOCUMENTATION_MATRIX.md
as the master event->document reference. (3) Add a formal **Knowledge Lifecycle**
(Observation->Issue->Decision->Implementation->Testing->History->Lesson->Memory->
Playbook) to GOVERNANCE. (4) Promote the DIA into a mandatory 15-step
**End-of-Session Checklist** in DEVELOPMENT_PLAYBOOK.
**Reasoning** Preserving the handoff history lets a fresh AI see *how* thinking
evolved, not just the latest state; the matrix + lifecycle make impact analysis
mechanical rather than tribal.
**Alternatives Considered** Keep handoff as rewrite + rely on git history
(rejected: a diff of a rewritten file does not convey trajectory at a glance).
**Consequences** AI_HANDOFF grows unbounded (acceptable — it is the reasoning
journal); the doc count rises to 15; the matrix and GOVERNANCE lifecycle must be
kept in sync (DIA item 12).

---

### D-006 — Add docs/engineering/ as a separate technical standards package
- Date: 2026-07-26
- Status: Accepted
- Related ADR: (process decision; extends ADR-004/005 with concrete standards)

**Context** An Engineering Readiness Review (Phase A) found EKOS mature at
process/knowledge management but silent on concrete, checklist-grade technical
standards (security, APIs, observability, testing enforcement, client
offline/sync, AI safety). The review (Phase B) asked where such standards
should live without redesigning EKOS.
**Decision** Add a new sibling top-level folder `docs/engineering/` (generated
by `scaffold-engineering-docs.sh`, same idempotent generator pattern as EKOS),
holding ~11 **consolidated** standards documents (not 20+) each carrying the
same metadata discipline as EKOS (Purpose/Owner/Applies To/When To
Read/When To Update/Related ADRs/Related Standards/Review Frequency). Extend
the AI/engineer startup workflow with one new step, **"Relevant Engineering
Standards"**, between Execution and Implementation. Add one DIA row (#13) for
when implementation changes a standard.
**Reasoning** EKOS governs *how work and knowledge flow*; engineering
standards govern *how software must be built* — a different responsibility,
so a new folder (not a 16th EKOS document) respects Law 1. Consolidating
~20 narrow topics into ~11 comprehensive documents keeps the package
maintainable at startup scale while covering the same ground. Reading only
the *relevant* standard per task (not the whole package) keeps the workflow as
lightweight as the rest of EKOS.
**Alternatives Considered** Fold standards into MEMORY (rejected: MEMORY is a
short distilled-rules file, not a checklist library — would bloat past its
purpose); one standard per narrow topic, ~20+ files (rejected: too much
maintenance overhead for current team size); put standards inside
`docs/project/` (rejected: mixes the knowledge-operating-system responsibility
with the technical-standards responsibility).
**Consequences** A new generator script (`scaffold-engineering-docs.sh`) must
be created and kept idempotent/non-destructive like `scaffold.sh` and
`scaffold-project-docs.sh`. GOVERNANCE, DEVELOPMENT_PLAYBOOK, README, MEMORY,
and DOCUMENTATION_MATRIX each needed a small, additive update (no
restructuring) to reference the new package.

---
_Append new entries below. Never renumber or edit existing IDs._
EOF
}

# ============================================================================
#  8. HISTORY.md — session journal (append)
# ============================================================================
gen_history() {
  write_file "$DOCS_DIR/HISTORY.md" <<'EOF'
# Engineering History (Session Journal)

## Purpose
The append-only chronological record of every engineering/AI session. Git
explains code changes; this explains *what happened in each session* and why.

## What belongs ONLY here
Per-session narrative: objective, work done, files touched, decisions/issues/
lessons created (by ID), next steps.

## What must NEVER be here
Current resume context → AI_HANDOFF. Health metrics → STATUS. This file is
**append-only** — never edit or delete a past entry.

## When to Update
Append one entry at the end of **every** session (always).

## Relationship
HISTORY cites IDs owned by DECISIONS (D-), ISSUE_TRACKER (ISS-),
LESSONS_LEARNED (LL-), RISK_REGISTER (R-). Create those first, cite here.

---

## Entry Format
```
## Session N — YYYY-MM-DD
- Branch: <branch> · Commit(s): <sha/range or "uncommitted">
**Objective** / **Completed Work** / **Files Created|Modified|Deleted**
**Tests Added** / **Decisions (D-)** / **Issues (ISS-)** / **Lessons (LL-)**
**Risks (R-)** / **TODO** / **Next Session**
```

---

## Session 1 — 2026-07-01
- Branch: main · Commit(s): uncommitted
**Objective** Author the frozen Architecture Package.
**Completed Work** ADR-001..007, principles, appendices, diagrams, readiness
report under `docs/architecture/`.
**Files Created** docs/architecture/*
**Decisions** D-001, D-002, D-003
**Next Session** Author the Engineering Execution Plan.

## Session 2 — 2026-07-15
- Branch: main · Commit(s): uncommitted
**Objective** Translate architecture into a phased execution plan.
**Completed Work** `docs/execution/` (execution-plan.md, phases.md, README.md).
**Files Created** docs/execution/*
**Next Session** Build the workspace generator.

## Session 3 — 2026-07-24
- Branch: main · Commit(s): uncommitted
**Objective** Generate the engineering monorepo skeleton.
**Completed Work** Created `scaffold.sh` (idempotent, non-destructive) covering
root config, `.github/`, `scripts/`, `contracts/`, `design-tokens/`, `infra/`,
`packages/`, `services/` (3 deployables + 14 modules), `apps/`, `config/`,
`docs/templates/`, guarded git init. Fixed a corrupted glyph in `err()`.
**Files Created** scaffold.sh
**Files Modified** scaffold.sh (bugfix + extended gen_root)
**Next Session** Add project governance docs.

## Session 4 — 2026-07-26
- Branch: main · Commit(s): uncommitted
**Objective** First-pass project governance docs (v1, 9 files).
**Completed Work** Created `scaffold-project-docs.sh` v1 generating STATUS,
ROADMAP, DECISIONS, HISTORY, ISSUE_TRACKER, CHANGELOG, MEMORY, TEST_PLAN,
RISK_REGISTER.
**Files Created** scaffold-project-docs.sh (v1)
**Next Session** Redesign as a full knowledge operating system.

## Session 5 — 2026-07-26
- Branch: main · Commit(s): uncommitted
**Objective** Design and implement EKOS v2 — a complete Engineering Knowledge
Operating System (14 documents) with explicit lifecycles, dependency graph,
and workflows.
**Completed Work** Rewrote `scaffold-project-docs.sh` (v2) to generate README,
GOVERNANCE, DEVELOPMENT_PLAYBOOK, AI_HANDOFF, STATUS, ROADMAP, DECISIONS,
HISTORY, ISSUE_TRACKER, CHANGELOG, MEMORY, TEST_PLAN, RISK_REGISTER,
LESSONS_LEARNED. Resolved four latent overlaps (STATUS/HANDOFF/HISTORY,
DECISIONS/LESSONS/MEMORY, ISSUE/RISK, HISTORY/CHANGELOG).
**Files Created** scaffold-project-docs.sh (v2, replaces v1)
**Decisions** D-004 (adopt EKOS)
**Lessons** LL-001 (knowledge maturity pipeline)
**TODO** Run the generator; begin Phase 0.
**Next Session** Materialize `docs/project/`; start platform-substrate.

## Session 6 — 2026-07-26
- Branch: main · Commit(s): uncommitted
**Objective** Apply design-review feedback to harden EKOS (v2.1).
**Completed Work** Reclassified AI_HANDOFF from rewrite to **append-only**
(session-block log); added `DOCUMENTATION_MATRIX.md` (master event->document
matrix + knowledge-flow diagram); added the formal **Knowledge Lifecycle** to
GOVERNANCE; promoted the DIA into a mandatory 15-step **End-of-Session
Checklist** in DEVELOPMENT_PLAYBOOK. Updated README/GOVERNANCE lifecycle tables
and cross-references; document count is now 15.
**Files Modified** scaffold-project-docs.sh (v2 -> v2.1)
**Decisions** D-005 (append-only handoff + matrix + lifecycle + checklist)
**TODO** Run the generator; begin Phase 0.
**Next Session** Materialize `docs/project/`; stand up emulators; implement
`packages/platform-substrate`.

## Session 7 — 2026-07-26
- Branch: main · Commit(s): uncommitted
**Objective** Run an Engineering Readiness Review (Phase A) and EKOS
Integration Review (Phase B) before Phase 0 implementation, then act on the
approved outcome: add a consolidated technical standards package without
redesigning EKOS.
**Completed Work** Delivered the Engineering Readiness Assessment (36
categories, maturity score 58/100, Phase 0 readiness 72/100, Top 20 gaps).
Reviewed and adopted user's refinement: consolidate ~20+ narrow standards into
~11 comprehensive documents with EKOS-style metadata headers
(Purpose/Owner/Applies To/When To Read/When To Update/Related ADRs/Related
Standards/Review Frequency). Added D-006. Updated `scaffold-project-docs.sh`
(v2.1 -> v2.2): README/GOVERNANCE/DEVELOPMENT_PLAYBOOK/MEMORY/
DOCUMENTATION_MATRIX each got small additive references to the new sibling
`docs/engineering/` package; DIA gained item 13; AI/engineer startup workflow
gained the "Relevant Engineering Standards" step between Execution and
Implementation. Created `scaffold-engineering-docs.sh` generating the 11-doc
`docs/engineering/` package.
**Files Created** scaffold-engineering-docs.sh
**Files Modified** scaffold-project-docs.sh (v2.1 -> v2.2)
**Decisions** D-006 (docs/engineering/ standards package)
**TODO** Run both generators; begin Phase 0 with CI/CD + secrets scanning +
observability + tenant-isolation test concurrently (Top 20 gaps #1-4).
**Next Session** Materialize `docs/project/` and `docs/engineering/`; start
platform-substrate with the relevant engineering standards in hand.

---
_Append new sessions below. Never edit entries above._
EOF
}

# ============================================================================
#  9. ISSUE_TRACKER.md — current work items
# ============================================================================
gen_issue_tracker() {
  write_file "$DOCS_DIR/ISSUE_TRACKER.md" <<'EOF'
# Issue Tracker

## Purpose
Current engineering work items: bugs, enhancements, technical debt, refactors,
and known limitations. Answers "What's broken or pending right now?"

## What belongs ONLY here
Concrete, actionable items that exist NOW, with status and root cause.

## What must NEVER be here
Future possibilities → RISK_REGISTER. Rationale for a design → DECISIONS.
Retrospective insight → LESSONS_LEARNED.

## When to Update
Mutable. Add on discovery; update status through the lifecycle; fill root cause
+ solution + regression test before closing. Mark closed — do not delete.

## Relationship
A realized RISK becomes an issue here. A fixed bug may spawn a LESSON and a
CHANGELOG entry (if user-visible).

---

## Priority: P0 (drop everything) · P1 (major, no workaround) · P2 (workaround exists) · P3 (minor)
## Status: Open → Investigating → In Progress → Blocked → Ready for Testing → Testing → Resolved → Closed (also: Won't Fix, Duplicate)

## Format
```
### ISS-XXX — <Title>
- Type: Bug | Enhancement | Tech Debt | Refactor | Known Limitation
- Priority: P0..P3 · Severity: Critical|High|Medium|Low · Status: <status>
- Module: <area> · Owner: <team> · Created: <date> · Updated: <date>
**Root Cause** / **Solution** / **Files Affected** / **Regression Tests** / **Notes**
```

---

### ISS-001 — scripts/validate/*.mjs are stub validators (always pass)
- Type: Tech Debt · Priority: P2 · Severity: Medium · Status: Open
- Module: scripts/validate · Owner: PLT · Created: 2026-07-24 · Updated: 2026-07-26
**Root Cause** Skeleton generator emitted validators that `exit 0` since no code
exists to check.
**Solution** _Pending — implement real checks once platform-substrate + first
module exist._
**Files Affected** scripts/validate/check-*.mjs
**Regression Tests** _Add a fixture with an intentional violation once real._
**Notes** Tracked so it isn't forgotten when code lands.

### ISS-002 — No pinned devDependencies in root package.json
- Type: Tech Debt · Priority: P2 · Severity: Low · Status: Open
- Module: root · Owner: PLT · Created: 2026-07-24 · Updated: 2026-07-26
**Root Cause** Skeleton left `devDependencies` empty (`TODO(PLT)`).
**Solution** _Pending — pin eslint, typescript, vitest, prettier in Phase 1._
**Files Affected** package.json
**Regression Tests** N/A (tooling).
**Notes** Blocks wiring real CI/lint/test.

---
_Add new issues with the next sequential ISS-XXX. Never reuse IDs._
EOF
}

# ============================================================================
#  10. CHANGELOG.md — user-facing releases (append)
# ============================================================================
gen_changelog() {
  write_file "$DOCS_DIR/CHANGELOG.md" <<'EOF'
# Changelog

## Purpose
The append-only record of **user-facing** changes, organized by release. Answers
"What shipped to users?" Follows Keep a Changelog + Semantic Versioning.

## What belongs ONLY here
Changes visible to an end user or API consumer: features, behavior changes,
deprecations, removals, fixes, security fixes.

## What must NEVER be here
Internal refactors, scaffolding, doc-only work, session narrative → HISTORY.
This is external-facing only.

## When to Update
Append under `[Unreleased]` as user-visible work lands; move to a version
heading at release. Never rewrite released sections.

---

## [Unreleased]
### Added
- _Nothing user-facing yet — repository is at the engineering-skeleton stage._
### Changed
- _none_
### Deprecated
- _none_
### Removed
- _none_
### Fixed
- _none_
### Security
- _none_

---

## [0.0.0] - 2026-07-24
### Added
- Engineering skeleton scaffolded (internal baseline marker; no user-facing
  behavior). Recorded as the comparison baseline, not a product release.

<!--
Release template:
## [X.Y.Z] - YYYY-MM-DD
### Added / Changed / Deprecated / Removed / Fixed / Security
- <entry> (link ISS-XXX where relevant; never disclose exploit details early)
-->
EOF
}

# ============================================================================
#  11. MEMORY.md — distilled current conventions
# ============================================================================
gen_memory() {
  write_file "$DOCS_DIR/MEMORY.md" <<'EOF'
# Project Memory

## Purpose
The **distilled, always-current** set of must-know conventions, constraints,
and standards. It is the graduated output of decisions and lessons: only rules
that are permanent and in force live here. Read this before writing any code.

## What belongs ONLY here
Current rules/conventions/constraints that are in force NOW.

## What must NEVER be here
Narrative of how a rule came to be → DECISIONS / LESSONS_LEARNED (link to them).
Session history → HISTORY. This file stores the *rule*, not the *story*.

## When to Update
Mutable. When a DECISION or LESSON becomes a durable rule, **promote** it here
(a one-line rule + a link). When a rule is retired, remove or mark it and record
the reversal in DECISIONS.

## Relationship (knowledge maturity pipeline)
DECISIONS/LESSONS_LEARNED (narrative, append) → MEMORY (rule, current). MEMORY
is the "graduated" layer; the story stays in the append logs.

---

## Project Overview
Dotstrap is an **AI-native Business Front Desk**: a public conversational front
door (anonymous + authenticated) backed by a modular-monolith core that turns
conversations into structured Work Items. Full picture: `Dotstrap.md`,
`docs/architecture/README.md`.

## Architecture Rules (FROZEN)
- Exactly **three deployables**: `core`, `ai-gateway`, `conversation-engine` (D-001, ADR-003).
- Exactly **14 bounded modules** in `core` — never merged/split (Appendix B/C).
- AI provider access **only** via `ai-gateway`, residency-first (D-003, ADR-004).
- Anonymous surface abuse controls are **launch-blocking** (ADR-005).
- Web + App share **tokens only**, never components (ADR-006).
- Events via **transactional outbox** + versioned schema (ADR-007).
- If code and architecture disagree, **architecture wins**.

## Repository Conventions
- pnpm workspaces monorepo: `apps/ services/ packages/ contracts/
  design-tokens/ infra/ config/ scripts/ docs/ .github/`.
- Each core module has six layers: `domain application infrastructure
  interfaces tests documentation`. Others import only a module's `interfaces/`.

## Naming Conventions
- Packages: `@dotstrap/<kebab-name>`. Modules: kebab-case (`workitem`,
  `search-indexer`). TS: PascalCase types, camelCase funcs. Regions: `eu us in`.

## Coding Standards
- TypeScript strict everywhere (`tsconfig.base.json`).
- No datastore SDK outside `packages/platform-substrate/src/repository` (D-002).
- No AI SDK outside `services/ai-gateway/src/providers` (D-003).
- Every event validates against `contracts/events/registry/` (ADR-007).

## Branch & Commit Style
- `main` always deployable; short-lived `feat/…|fix/…` branches; PRs per
  `.github/CODEOWNERS`.
- Conventional Commits enforced by `commitlint.config.cjs`. Example:
  `feat(workitem): add create-work-item use case`.

## Technology Stack
- Backend: TypeScript + Node 20, Cloud Run. Web: Next.js. App: Flutter/Dart.
- Data: Firestore (regional), Pub/Sub, BigQuery. Infra: Terraform, Firebase.
- **No new technologies without an ADR** (Constitution Ch.4).

## Things Never To Do
- Never read another module's Firestore collection directly.
- Never call an AI SDK outside `ai-gateway`.
- Never silently edit an accepted ADR or an append-only doc — supersede it.
- Never merge/split the 14 modules without a new ADR.
- Never commit `.env`, service-account JSON, or any secret.
- Never bypass the tenant-scoped repository "for convenience."

## Reusable Knowledge
- `emit_pair()` in `scripts/` keeps `.sh`/`.ps1` twins in sync from one source.
- The idempotent `write_file()`/`--dry-run`/`--force`+confirm pattern is the
  standard for any future generator.

## AI Instructions
1. Treat `docs/architecture/` + `docs/execution/` as frozen/read-only.
2. Prefer **generator scripts** over bulk direct file creation (LL-002).
3. Obey GOVERNANCE; run the DIA checklist every session.
4. Never invent a 4th deployable/15th module/new tech without flagging an ADR.
5. Before implementing, read the relevant `docs/engineering/` standards for
   the area touched (see DEVELOPMENT_PLAYBOOK "Relevant Engineering
   Standards") — don't guess at security/testing/observability conventions.
6. End every session: append HISTORY and append a new AI_HANDOFF block.

## Known Assumptions
- MVP launches single-region first (`eu` default in `.env.example`); multi-
  region follows staged GA (Exec §19).
- Firestore + Pub/Sub + Firebase Auth are the assumed primitives until an ADR
  changes them.
EOF
}

# ============================================================================
#  12. TEST_PLAN.md — testing strategy
# ============================================================================
gen_test_plan() {
  write_file "$DOCS_DIR/TEST_PLAN.md" <<'EOF'
# Test Plan

## Purpose
The project's testing **strategy and coverage posture** — not individual tests
(those live in each module's `tests/` layer). Answers "What testing is expected,
and what's still untested?"

## What belongs ONLY here
Philosophy, coverage goals, per-area coverage status, test categories, critical
regression suite, pending test work.

## What must NEVER be here
Bug records → ISSUE_TRACKER. Individual test code → the module. 

## When to Update
Mutable. Update when philosophy/goals change, coverage materially shifts, a new
category is introduced, or the critical regression suite changes.

---

## Testing Philosophy
- Tenant-isolation tests are **mandatory** for any repository-touching module
  (H3 — required CI gate).
- Test through published `interfaces/`, not internals (ADR-003 alignment).
- Contract tests validate against `contracts/` (the source of truth).
- No test depends on a live AI provider — `ai-gateway` adapters are mocked.

## Coverage Goals
| Area | Target | Notes |
|---|---|---|
| packages/platform-substrate | ≥90% | Load-bearing; platform-wide blast radius |
| core modules (domain/application) | ≥80% | Business logic |
| core modules (infrastructure) | ≥60% | Mostly wiring |
| ai-gateway | ≥85% | Security/residency-critical |
| conversation-engine | ≥85% | Abuse controls launch-blocking |
| apps/web, apps/app | ≥60% | Prioritize a11y + critical flows |

## Module Coverage (skeleton stage — all 0%)
| Module | Unit | Integration | E2E | Status |
|---|---|---|---|---|
| platform-substrate/* | 0% | 0% | N/A | Not started |
| identity | 0% | 0% | 0% | Not started |
| workitem | 0% | 0% | 0% | Not started |
| ai-gateway | 0% | 0% | 0% | Not started |
| conversation-engine | 0% | 0% | 0% | Not started |

## Test Categories
- **Unit** — Vitest (TS, planned/unpinned), `flutter test` (Dart). Domain + use
  cases with mocked repo/eventbus.
- **Integration** — against `infra/emulators/firebase.json` (Firestore/PubSub/
  Auth); module↔module via interfaces.
- **E2E** — full flow (anonymous conversation → Work Item → notification).
- **Performance** — load-test conversation-engine abuse controls pre-launch.
- **Security** — STRIDE threat model per surface; secret + dependency scanning.

## Critical Regression Suite (never allowed to regress)
| Test | Why Critical | Status |
|---|---|---|
| Cross-tenant read/write denied by repository | H3 gate | Not written |
| Anonymous rate limit triggers under burst | ADR-005 | Not written |
| Region with no enabled AI provider fails closed | ADR-004 | Not written |
| Outbox event never lost on crash between write+publish | ADR-007 | Not written |

## Pending Tests
- [ ] Tenant-isolation harness (blocks platform-substrate).
- [ ] Event-schema compatibility wired to `check-event-schemas.mjs`.
- [ ] a11y harness for web + app (WCAG AA gate).

## Per-Feature Testing Checklist (Definition of Done)
- [ ] Unit tests for domain/application logic.
- [ ] Tenant-isolation test if repository is touched.
- [ ] Contract test if an API/event changes.
- [ ] Security checklist (`docs/templates/security/SECURITY_CHECKLIST.md`).
- [ ] Regression test added for any bug fixed (link ISS-XXX).

## Coverage Dashboard
- URL: _TBD_ · Last measured: _never (no tests yet)_
EOF
}

# ============================================================================
#  13. RISK_REGISTER.md — future problems
# ============================================================================
gen_risk_register() {
  write_file "$DOCS_DIR/RISK_REGISTER.md" <<'EOF'
# Risk Register

## Purpose
Tracks **future possible problems** before they become issues. Answers "What
might go wrong?" ISSUE_TRACKER is *now*; this is *might-happen*.

## What belongs ONLY here
Potential problems with probability, impact, mitigation, and contingency.

## What must NEVER be here
Current problems → ISSUE_TRACKER (a realized risk is marked here AND opened
there). Design rationale → DECISIONS.

## When to Update
Mutable. Add on identification; update status on mitigation; mark `Realized`
(and open an issue) when it materializes; mark `Retired` when no longer
relevant. Never delete — retired risks are history. Review Active risks each
milestone.

## Categories
Technical · Architecture · Infrastructure · Security · Operations · Business ·
Dependencies · Vendor

## Format
```
### R-XXX — <description>
- Category / Probability(Low|Med|High) / Impact(Low|Med|High|Critical)
- Status: Active | Mitigated | Realized | Retired · Owner · Review Date
**Description** / **Mitigation** / **Contingency Plan**
```

---

### R-001 — No permitted AI provider available in a launch region
- Category: Vendor · Probability: Medium · Impact: Critical
- Status: Active · Owner: AIE · Review: 2026-08-15
**Description** ADR-004 requires a hard residency filter; a region with zero
enabled providers cannot serve AI features.
**Mitigation** Track provider DPA/compliance per region ahead of GA; keep a
backup candidate per region.
**Contingency Plan** Delay GA for that region only; never fall back to a
non-compliant or cross-region provider (prohibited by ADR-004).

### R-002 — Tenant isolation bug in platform-substrate undetected
- Category: Security · Probability: Low · Impact: Critical
- Status: Active · Owner: PLT+SEC · Review: 2026-08-15
**Description** Every module depends on the shared repository; one bug = cross-
tenant leak platform-wide.
**Mitigation** Mandatory tenant-isolation CI gate (H3) before any module uses
the repo in prod; dedicated security review of the repository.
**Contingency Plan** Feature-flag kill-switch; incident runbook; append-only
audit trail to assess blast radius.

### R-003 — Anonymous surface abused before controls verified
- Category: Security · Probability: Medium · Impact: High
- Status: Active · Owner: AIE+SEC · Review: 2026-08-15
**Description** `conversation-engine` is public; launching before rate limiting/
circuit breaker/bot-challenge are load-verified invites cost abuse.
**Mitigation** Abuse controls launch-blocking (ADR-005); load-test sign-off
before any public deploy.
**Contingency Plan** Circuit breaker + degradation ladder auto-throttle; manual
feature-flag kill-switch.

### R-004 — Documentation drifts from reality as team scales
- Category: Operations · Probability: Medium · Impact: Medium
- Status: Active · Owner: PLT · Review: 2026-09-01
**Description** As contributors grow, sessions may skip the DIA checklist and
EKOS could drift from the code.
**Mitigation** DIA is part of Definition of Done (GOVERNANCE); PR template
references it; two docs (HISTORY, AI_HANDOFF) required every session.
**Contingency Plan** Periodic doc-audit session; add a CI lint that fails a PR
touching `services/` without a HISTORY append.

---
_Add new risks with the next sequential R-XXX. Never reuse retired IDs._
EOF
}

# ============================================================================
#  14. LESSONS_LEARNED.md — retrospective insight (append)
# ============================================================================
gen_lessons() {
  write_file "$DOCS_DIR/LESSONS_LEARNED.md" <<'EOF'
# Lessons Learned

## Purpose
The append-only record of **insights reality taught us** — from incidents,
mistakes, surprises, or postmortems. Answers "What did we learn the hard way?"

## What belongs ONLY here
A lesson: what happened, what we expected, what we learned, and what we changed
as a result.

## What must NEVER be here
A deliberate up-front choice → DECISIONS. A current rule → MEMORY (a lesson may
be *promoted* into MEMORY, but the narrative stays here). Never edit past
lessons — append corrections.

## When to Update
Append whenever something surprised you, a bug had an instructive root cause, or
a postmortem completes.

## Relationship (knowledge maturity pipeline)
LESSONS_LEARNED (narrative, append) → if it becomes a durable rule → promote a
one-line rule into MEMORY (link back here). Distinct from DECISIONS: a decision
is a *choice made*; a lesson is a *truth discovered*.

---

## Format
```
### LL-XXX — <Title>
- Date: YYYY-MM-DD · Category: <e.g. Security, Process, Architecture, Ops>
- Related: ISS-XXX / D-XXX / R-XXX (if any)
**What happened** / **What we expected** / **What we learned** / **What changed**
```

---

### LL-001 — Separate the knowledge-maturity stages
- Date: 2026-07-26 · Category: Process
- Related: D-004
**What happened** Designing EKOS, we found "decisions", "lessons", and "current
rules" kept colliding into one document.
**What we expected** One "knowledge" file could hold all three.
**What we learned** They have different lifecycles: decisions and lessons are
append (immutable narrative); rules are mutable (current only). Collapsing them
either loses history or lets stale rules linger.
**What changed** Split into DECISIONS (why, append), LESSONS_LEARNED (what we
learned, append), MEMORY (current rule, mutable) with an explicit promotion
pipeline.

### LL-002 — Generator-first beats files-first for large scaffolds
- Date: 2026-07-26 · Category: Process
- Related: HISTORY Session 3/4
**What happened** A large scaffold was initially produced as many direct files;
the project owner redirected to a single runnable generator script, twice.
**What we expected** Direct file creation would be fastest.
**What we learned** A single idempotent generator is reproducible across
machines, re-runnable safely, and reviewable as one artifact.
**What changed** Standardized on idempotent generator scripts
(`write_file` + `--dry-run` + `--force`+confirm) for all scaffolding; recorded
as a rule in MEMORY ("Reusable Knowledge").

---
_Append new lessons with the next sequential LL-XXX. Never edit entries above._
EOF
}

# ----------------------------------------------------------------------------
#  MAIN
# ----------------------------------------------------------------------------
main() {
  hdr "Dotstrap EKOS Generator v${SCRIPT_VERSION}"
  info "target: $DOCS_DIR"
  [[ $DRY_RUN -eq 1 ]] && warn "DRY RUN — no files will be written"
  [[ $FORCE  -eq 1 ]] && warn "FORCE — existing files may be overwritten (with prompt)"

  # Generated in dependency order (map -> rules -> workflow -> knowledge ...)
  gen_readme
  gen_governance
  gen_playbook
  gen_documentation_matrix
  gen_ai_handoff
  gen_status
  gen_roadmap
  gen_decisions
  gen_history
  gen_issue_tracker
  gen_changelog
  gen_memory
  gen_test_plan
  gen_risk_register
  gen_lessons

  hdr "Done"
  ok  "created:     $FILES_CREATED file(s)"
  log "skipped:     $FILES_SKIPPED file(s) (already existed)"
  [[ $FILES_OVERWRITTEN -gt 0 ]] && warn "overwritten: $FILES_OVERWRITTEN file(s)"
  ok  "new dirs:    $DIRS_CREATED"
  echo
  info "docs/project/ is the Engineering Knowledge Operating System (EKOS)."
  info "New here? Read docs/project/README.md first."
  info "Continuing work? Open docs/project/AI_HANDOFF.md — it is the baton."
  info "Every session: run the DIA checklist in docs/project/GOVERNANCE.md."
}

main "$@"
