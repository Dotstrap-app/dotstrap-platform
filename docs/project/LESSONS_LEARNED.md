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
