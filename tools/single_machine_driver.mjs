#!/usr/bin/env node
// External loopback driver for the single-machine walking-skeleton smoke.
// It sends the v1 10-byte-header op-shaped frames and checks the replies.
import net from 'node:net';

const target = process.argv[2] || '127.0.0.1:18080';
const [host, portText] = target.split(':');
const port = Number(portText || 18080);

function frame(op) {
  const b = Buffer.alloc(12);
  b.writeUInt32BE(8, 0); // length = 6 + body (2-byte body here)
  b[4] = op;
  b[5] = 0;
  b.writeUInt32BE(1, 6);
  return b;
}

function sendOne(op) {
  return new Promise((resolve, reject) => {
    const c = net.connect(port, host, () => c.write(frame(op)));
    let data = '';
    c.on('data', (d) => (data += d.toString()));
    c.on('end', () => resolve(data));
    c.on('error', reject);
    setTimeout(() => reject(new Error('timeout op=' + op)), 5000);
  });
}

const seq = [[0x01, 'CONNECT-OK\n'], [0x03, 'PUB-OK\n'], [0x0b, 'MSG\n'], [0x05, 'ACK-OK\n'], [0x0b, 'EMPTY\n']];
let ok = true;
for (const [op, want] of seq) {
  const got = await sendOne(op);
  const pass = got === want;
  if (!pass) ok = false;
  console.log((pass ? 'PASS ' : 'FAIL ') + op.toString(16) + ' got ' + JSON.stringify(got));
}
console.log(ok ? 'single-machine driver: sequence PASS' : 'single-machine driver: sequence FAIL');
process.exit(ok ? 0 : 1);
