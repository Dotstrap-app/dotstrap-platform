// Path:    scripts/validate/index.mjs
// Purpose: Run every architecture guardrail; non-zero exit fails CI.
// Owner:   PLT + SEC
import { spawnSync } from 'node:child_process';
const checks = [
  'check-folder-structure.mjs',
  'check-module-boundaries.mjs',
  'check-no-direct-datastore.mjs',
  'check-event-schemas.mjs',
];
let failed = 0;
for (const c of checks) {
  const r = spawnSync('node', [`scripts/validate/${c}`], { stdio: 'inherit' });
  if ((r.status ?? 1) !== 0) failed++;
}
if (failed) { console.error(`\n${failed} architecture check(s) failed.`); process.exit(1); }
console.log('All architecture guardrails passed.');
