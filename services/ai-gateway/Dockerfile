# Path: services/ai-gateway/Dockerfile | Owner: PLT
# TODO(PLT): Cloud Run image; min-instances>=1 set at deploy (G8).
FROM node:20-slim AS base
WORKDIR /app
CMD ["node","dist/main.js"]  # TODO(AIE)
