#!/usr/bin/env node
// Ordering witness for the single-machine walking skeleton. The data is a
// model only; the real gate still needs a live loopback run.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const traces = JSON.parse(fs.readFileSync(path.join(root, 'evidence/single-machine-walking-skeleton/witness-traces.json'), 'utf8'));

function first(a, name) { return a.indexOf(name); }
function check(name, a) {
  const errs = [];
  const before = (x, y) => { if (first(a, x) < 0 || first(a, y) < 0 || first(a, x) > first(a, y)) errs.push(x + ' must precede ' + y); };
  before('CONNECT', 'AUTH'); before('AUTH', 'PUB'); before('PUB', 'STORE_COMMIT');
  before('STORE_COMMIT', 'STORE_APPLY'); before('STORE_APPLY', 'PUB_OK'); before('PUB_OK', 'PULL');
  before('PULL', 'CLAIM'); before('CLAIM', 'MSG'); before('MSG', 'ACK'); before('ACK', 'GROUP_COMMIT');
  before('GROUP_COMMIT', 'GROUP_APPLY'); before('GROUP_APPLY', 'ACK_OK'); before('ACK_OK', 'KILL_RESTART'); before('KILL_RESTART', 'REPULL_EMPTY');
  return errs;
}

let ok = true;
for (const [name, trace] of Object.entries(traces)) {
  const errs = check(name, trace);
  const good = name === 'good';
  if (good && errs.length) { ok = false; console.log('FAIL good: ' + errs[0]); }
  if (!good && !errs.length) { ok = false; console.log('FAIL bad case accepted: ' + name); }
  if (!good && errs.length) console.log('red ok: ' + name + ' -> ' + errs[0]);
}
console.log(ok ? 'witness: good passes; all bad traces rejected' : 'witness: FAILED');
process.exit(ok ? 0 : 1);
