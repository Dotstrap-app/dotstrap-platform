// Path:    scripts/lib/run.mjs
// Purpose: Node dispatcher so `pnpm <task>` calls the OS-correct script.
// Owner:   PLT
// TODO(PLT): expand mapping as scripts gain real behavior.
import { spawnSync } from 'node:child_process';
import { platform } from 'node:os';
const task = process.argv[2];
if (!task) { console.error('usage: run.mjs <task>'); process.exit(2); }
const isWin = platform() === 'win32';
const cmd = isWin ? 'pwsh' : 'bash';
const file = isWin ? `scripts/${task}.ps1` : `scripts/${task}.sh`;
const args = isWin ? ['-File', file] : [file];
const r = spawnSync(cmd, args, { stdio: 'inherit' });
process.exit(r.status ?? 1);
