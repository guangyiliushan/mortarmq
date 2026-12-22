#!/usr/bin/env node
// Must-be-red: early PUB_OK build (brokerlet arg 5 = early-pub-ok) without data.
// The timing/consistency check must catch: produced_total > 0 but no data.bin.
import fs from 'node:fs';
import path from 'node:path';
const dir = process.argv[2];
const metrics = fs.readFileSync(path.join(dir, 'metrics.txt'), 'utf8');
const m = metrics.match(/mortarmq_topic_messages_produced_total\{topic="t"\} (\d+)/);
const produced = m ? Number(m[1]) : 0;
const hasData = fs.existsSync(path.join(dir, 'data.bin'));
if (produced > 0 && !hasData) {
  console.log('timing witness CAUGHT early PUB_OK: produced=' + produced + ' but data.bin is missing');
  process.exit(0);
}
console.log('NOT caught: produced=' + produced + ' hasData=' + hasData);
process.exit(1);