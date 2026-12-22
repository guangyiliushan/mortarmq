#!/usr/bin/env node
// Must-be-red R3: an in-process auto-echo server answers the driver sequence
// with no Store, no data.bin and no witness. Driver may PASS; reconcile must
// not be possible.
import net from 'node:net';

const port = 18200 + Math.floor(Math.random() * 500);
let firstPull = false;
function uv(v) { const a = []; while (v >= 0x80) { a.push((v & 0x7f) | 0x80); v = Math.floor(v / 128); } a.push(v); return Buffer.from(a); }
function u16(v) { const b = Buffer.alloc(2); b.writeUInt16BE(v); return b; }
function u32(v) { const b = Buffer.alloc(4); b.writeUInt32BE(v); return b; }
function u64(v) { const b = Buffer.alloc(8); b.writeBigUInt64BE(BigInt(v)); return b; }
function fld(t, d) { return Buffer.concat([uv(t), uv(d.length), d]); }
function msgFrame(reqId) {
  const p = Buffer.concat([u64(5), Buffer.from('0123456789abcdef'), u16(0)]);
  const g = Buffer.concat([Buffer.from('0123456789abcdef'), u64(1), u64(1), u64(1), u64(1)]);
  const d = Buffer.concat([u64(1), u64(1)]);
  const mid = Buffer.alloc(16); mid[15] = 1;
  const key = Buffer.concat([u32(2), Buffer.from('k1')]);
  const meta = Buffer.concat([fld(1, u16(1)), fld(3, p), fld(5, g), fld(7, d), fld(9, u16(1)), fld(11, mid), fld(13, key), fld(15, Buffer.alloc(0))]);
  const body = Buffer.concat([uv(meta.length), meta, uv(1), Buffer.from('v')]);
  const b = Buffer.alloc(10 + body.length);
  b.writeUInt32BE(6 + body.length, 0); b[4] = 0x0a; b[5] = 0; b.writeUInt32BE(reqId, 6); body.copy(b, 10);
  return b;
}
const srv = net.createServer((sock) => {
  sock.on('data', (buf) => {
    const op = buf[4];
    let r = Buffer.from('BAD-FRAME\n');
    if (op === 1) r = Buffer.from('CONNECT-OK\n');
    else if (op === 2) r = Buffer.from('DECLARE-OK\n');
    else if (op === 4) r = Buffer.from('SUB-OK\n');
    else if (op === 3) r = Buffer.from('PUB-OK\n');
    else if (op === 0x0b) { r = firstPull ? Buffer.from('EMPTY\n') : msgFrame(buf.readUInt32BE(6)); firstPull = true; }
    else if (op === 5) r = Buffer.from('ACK-OK\n');
    else if (op === 0x0f) r = Buffer.from('CREDIT-OK\n');
    sock.write(r);
  });
});
await new Promise((resolve) => srv.listen(port, '127.0.0.1', resolve));
process.argv[2] = '127.0.0.1:' + port;
process.on('exit', (code) => {
  console.log('auto-echo driver exit=' + code + '; no data.bin/witness -> cannot fill persistence evidence: ' +
    (code === 0 ? 'CAUGHT' : 'not accepted'));
});
await import('./single_machine_driver.mjs');