// Path:    packages/platform-substrate/src/outbox/index.ts
// Purpose: Transactional outbox writer (ADR-007). Business write + events commit
//          atomically; a relay publishes to Pub/Sub with orderingKey=aggregateId.
// Owner:   PLT
// TODO(PLT): implement in Phase 1. Consumers must be idempotent on eventId.
export {};
