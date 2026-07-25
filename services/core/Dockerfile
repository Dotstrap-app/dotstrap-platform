# Path:    services/core/Dockerfile
# Purpose: Container image for dotstrap-core (Cloud Run). Placeholder.
# Owner:   PLT
# TODO(PLT): finalize in Phase 1. Multi-stage build; non-root; distroless base.
FROM node:20-slim AS base
WORKDIR /app
# TODO: COPY + pnpm install --prod + build
CMD ["node", "dist/main.js"]  # TODO(CORE): real entrypoint
