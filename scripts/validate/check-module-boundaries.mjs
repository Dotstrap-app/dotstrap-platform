// Path:    scripts/validate/check-module-boundaries.mjs
// Purpose: Enforce ADR-003 import boundaries — a module may import another
//          module's published interface only, never its internals/datastore;
//          AI provider SDKs only inside services/ai-gateway (ADR-004).
// Owner:   PLT + SEC
// TODO(PLT): implement import graph scan in Phase 1.
console.log('[boundaries] would scan import graph for cross-module violations');
process.exit(0);
