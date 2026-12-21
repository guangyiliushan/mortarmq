#!/usr/bin/env node
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const SKIP = new Set(['.git', '_build', 'node_modules', '.mooncakes', 'archive']);

function walk(dir) {
  const out = [];
  for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
    if (SKIP.has(e.name)) continue;
    const p = path.join(dir, e.name);
    if (e.isDirectory()) out.push(...walk(p));
    else out.push(p);
  }
  return out;
}

const files = walk(root);
const problems = [];
const forbidden = /(^|[^A-Za-z0-9_])(archive|research|experiments)[\\/]/;

if (!fs.existsSync(path.join(root, 'moon.mod'))) problems.push('moon.mod missing at repo root');

let sourceCount = 0;
for (const f of files) {
  const rel = path.relative(root, f).replaceAll('\\', '/');
  const text = fs.readFileSync(f, 'utf8');
  if (rel.endsWith('.mbt')) {
    sourceCount++;
    if (forbidden.test(text)) problems.push('forbidden build-path reference in ' + rel);
  }
  if (rel === 'moon.mod' || rel.endsWith('/moon.pkg') || rel === 'moon.pkg') {
    if (forbidden.test(text)) problems.push('forbidden build-path reference in ' + rel);
  }
  if (rel.startsWith('.github/workflows/') && rel.endsWith('.yml')) {
    if (!text.includes('--target native')) problems.push('workflow lacks native target gate: ' + rel);
    if (text.includes('archive')) problems.push('workflow names archive: ' + rel);
  }
}

if (!fs.existsSync(path.join(root, 'archive', 'legacy-2026-12-18', 'moon.mod'))) {
  problems.push('archive snapshot missing');
}
if (fs.existsSync(path.join(root, 'broker'))) problems.push('old top-level package still on build path: broker');

console.log('boundary check: ' + sourceCount + ' source files, ' + problems.length + ' problems');
for (const p of problems) console.error('boundary: ' + p);
if (problems.length) process.exit(1);
