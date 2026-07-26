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
