# Engineering Scripts

> Part of the Dotstrap monorepo. Implements the FROZEN Architecture Package.
> This folder is an engineering skeleton — no business logic yet.

Cross-platform entrypoints. Each has a `.sh` (Linux/macOS/WSL/Git-Bash) and a
`.ps1` (Windows) twin with identical behavior.

| Script | Purpose |
|---|---|
| bootstrap | Full first-time workspace setup (idempotent) |
| setup | Install/refresh dependencies |
| doctor | Validate prerequisites + environment |
| lint | Lint + format + architecture guardrails |
| test | Unit + contract + tenant-isolation gates |
| dev | Start local emulators + watchers |
| release | Staged, per-deployable release (Exec §19) |

`scripts/validate/` holds architecture-validation scripts (run in CI).
`scripts/lib/` holds shared helpers.

---
_Do not modify architecture here. Source of truth: `docs/architecture/`._
