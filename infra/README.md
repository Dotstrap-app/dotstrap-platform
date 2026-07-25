# Infrastructure (dotstrap-infra)

> Part of the Dotstrap monorepo. Implements the FROZEN Architecture Package.
> This folder is an engineering skeleton — no business logic yet.

Terraform for the global identity project + regional data/compute projects
(ADR-001, ADR-003). Region-by-region; residency preserved. Emulators under
`emulators/` for local dev.

Layout:
- `modules/` — reusable TF modules (run, pubsub, firestore, secrets, gateway).
- `envs/` — per-environment roots (global, eu, us, in).
- `emulators/` — Firebase/Firestore/PubSub emulator config.

---
_Do not modify architecture here. Source of truth: `docs/architecture/`._
