# Event Schema Registry (ADR-007)

Every domain event conforms to the versioned envelope (`envelope.schema.json`)
and carries a payload validated by a registered schema in `registry/`.

Rules:
- At-least-once delivery; consumers idempotent on `eventId`.
- Ordering key = `aggregateId`.
- Additive payload changes bump minor; breaking changes = new `eventVersion` + ADR.

See Appendix E for the catalog. TODO(PLT): add one schema file per event.
