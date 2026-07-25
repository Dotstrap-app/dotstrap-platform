// Path:    scripts/validate/check-event-schemas.mjs
// Purpose: Enforce ADR-007 — every emitted event has a registered, versioned
//          JSON Schema; payload changes follow additive/backward-compat rules.
// Owner:   PLT
// TODO(PLT): validate contracts/events/registry against emitted event names.
console.log('[events] would validate event names against the schema registry');
process.exit(0);
