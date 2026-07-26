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
