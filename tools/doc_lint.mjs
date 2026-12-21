#!/usr/bin/env node
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');

function findDocs() {
  const candidates = [path.join(root, 'docs'), path.resolve(root, '../docs')];
  for (const c of candidates) {
    if (fs.existsSync(c) && fs.statSync(c).isDirectory()) return c;
  }
  return null;
}

function walk(dir) {
  const out = [];
  for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
    const p = path.join(dir, e.name);
    if (e.isDirectory()) out.push(...walk(p));
    else if (e.name.endsWith('.md')) out.push(p);
  }
  return out;
}

const docs = findDocs();
if (!docs) {
  console.error('doc-lint: docs directory not found');
  process.exit(1);
}

const files = walk(docs).sort();
if (files.length !== 20) {
  console.error('doc-lint: expected 20 design documents, found ' + files.length);
  process.exitCode = 1;
}

let links = 0;
let broken = 0;
for (const f of files) {
  const text = fs.readFileSync(f, 'utf8');
  for (const m of text.matchAll(/\]\(([^\s)]+)(?:\s+"[^"]*")?\)/g)) {
    let target = m[1].trim();
    if (/^[a-z]+:/i.test(target) || target.startsWith('#')) continue;
    const hash = target.indexOf('#');
    if (hash >= 0) target = target.slice(0, hash);
    if (!target) continue;
    links++;
    let decoded = target;
    try { decoded = decodeURIComponent(target); } catch {}
    const abs = path.resolve(path.dirname(f), decoded);
    if (!fs.existsSync(abs)) {
      broken++;
      console.error('doc-lint: broken ' + path.relative(root, f) + ' -> ' + m[1]);
    }
  }
}

console.log('doc-lint: ' + files.length + ' files, ' + links + ' links, ' + broken + ' broken');
if (broken) process.exit(1);
