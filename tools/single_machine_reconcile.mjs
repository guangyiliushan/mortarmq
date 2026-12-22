#!/usr/bin/env node
// Reconcile a single-machine state dir: decode data.bin v3 record batches,
// compare key/value with the last_* files and check the commit witness.
import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';

const dir = process.argv[2];
if (!dir) { console.error('usage: node tools/single_machine_reconcile.mjs <state-dir>'); process.exit(2); }

const read = (n) => fs.readFileSync(path.join(dir, n));
const data = read('data.bin');
let off = 0;
let count = 0;
let expected = 0;
const recs = [];
while (off < data.length) {
  const base = Number(data.readBigUInt64BE(off));
  if (data[off + 12] !== 3 || data[off + 13] !== 0) throw new Error('bad header');
  const n = data.readUInt32BE(off + 20);
  if (base !== expected) throw new Error('base_offset gap');
  let o = off + 64;
  for (let i = 0; i < n; i++) {
    const rl = data.readUInt32BE(o);
    const mid = data.subarray(o + 4, o + 20).toString('hex');
    const keyLen = data.readUInt16BE(o + 44);
    const hdrLen = data.readUInt16BE(o + 46);
    const valLen = data.readUInt32BE(o + 48);
    recs.push({
      mid,
      producerSeq: data.readBigUInt64BE(o + 36),
      key: data.subarray(o + 52, o + 52 + keyLen),
      value: data.subarray(o + 52 + keyLen + hdrLen, o + 52 + keyLen + hdrLen + valLen),
    });
    o += rl;
    expected++;
    count++;
  }
  off = o;
}
if (off !== data.length) throw new Error('data length not exhausted');
const lastKey = read('last_key.bin');
const lastValue = read('last_value.bin');
const last = recs[recs.length - 1];
const byteEq = last.key.equals(lastKey) && last.value.equals(lastValue);
const ids = new Set(recs.map(r => r.mid));
if (!byteEq) throw new Error('key/value mismatch');
if (ids.size !== recs.length) throw new Error('message_id not unique');

let witness = null;
for (const f of ['commit.0', 'commit.1']) {
  const b = read(f);
  if (b.subarray(0, 4).toString() !== 'MMQS') throw new Error('bad witness magic');
  const gen = Number(b.readBigUInt64BE(8));
  if (!witness || gen > witness.gen) witness = { f, gen, commit: Number(b.readBigUInt64BE(48)), end: Number(b.readBigUInt64BE(80)), hash: b.subarray(88, 120).toString('hex') };
}
const digest = crypto.createHash('sha256').update(data).digest('hex');
if (witness.commit !== count + 1) throw new Error('commit_end mismatch');
if (witness.end !== data.length) throw new Error('end_byte mismatch');
if (witness.hash !== digest) throw new Error('prefix_hash mismatch');
console.log('records=' + count + ' last_message_id=' + last.mid + ' key_value_byte_equal=' + byteEq +
  ' witness=' + witness.f + ' gen=' + witness.gen + ' commit_end=' + witness.commit + ' end=' + witness.end);
console.log('reconcile PASS');