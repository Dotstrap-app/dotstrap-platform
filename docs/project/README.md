# Dotstrap — Engineering Knowledge Operating System (EKOS)

## Purpose
This folder (`docs/project/`) is the **living memory** of the Dotstrap
repository. It exists so that **any engineer or AI assistant can understand the
entire project, continue anyone's work, and maintain the system for years —
without tribal knowledge and without reading months of git history**.

`docs/architecture/` and `docs/execution/` are **frozen** (the law and the
build sequence). This folder is the **living layer** on top of them.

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
docs/architecture/  (frozen law)  →  docs/execution/ (frozen sequence)
        ↓
README → GOVERNANCE → DEVELOPMENT_PLAYBOOK → DOCUMENTATION_MATRIX → MEMORY
        ↓
ROADMAP → STATUS → AI_HANDOFF → HISTORY
        ↓
DECISIONS · ISSUE_TRACKER · TEST_PLAN · RISK_REGISTER · LESSONS_LEARNED
        ↓
CHANGELOG (release projection)
```
Why this order: knowledge flows from immutable law → rules → workflow →
distilled must-knows → plans → present → resume-point → history → derived
records. No document requires anything *below* it, so you can always start at
README and descend.

## Where do I start?
- **New AI assistant?** Read in this exact order: README → GOVERNANCE → MEMORY
  → AI_HANDOFF → STATUS → latest HISTORY → ROADMAP. See AI_HANDOFF.md and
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
2026-07-26 — EKOS v2 initial generation.
