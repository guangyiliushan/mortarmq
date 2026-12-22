#!/usr/bin/env node
// External loopback driver for the single-machine walking-skeleton smoke.
// CONNECT now carries the real 10-field meta table; the other ops are shaped.
import net from 'node:net';
import crypto from 'node:crypto';

const target = process.argv[2] || '127.0.0.1:18080';
const [host, portText] = target.split(':');
const port = Number(portText || 18080);

function uv(v) {
  const a = [];
  while (v >= 0x80) { a.push((v & 0x7f) | 0x80); v = Math.floor(v / 128); }
  a.push(v);
  return Buffer.from(a);
}
function u16(v) { const b = Buffer.alloc(2); b.writeUInt16BE(v); return b; }
function u32(v) { const b = Buffer.alloc(4); b.writeUInt32BE(v); return b; }
function u64(v) { const b = Buffer.alloc(8); b.writeBigUInt64BE(BigInt(v)); return b; }
function fld(tag, data) { return Buffer.concat([uv(tag), uv(data.length), data]); }

function connectBody() {
  const meta = Buffer.concat([
    fld(1, Buffer.from([1])),
    fld(3, u64(7)), fld(5, u64(0)),
    fld(7, Buffer.concat([u32(3), Buffer.from('tok')])),
    fld(9, Buffer.concat([u16(1), Buffer.from('a')])),
    fld(11, Buffer.concat([u16(1), Buffer.from('n')])),
    fld(13, u16(2)), fld(15, u16(1)), fld(17, u32(1024)), fld(19, u32(256)),
  ]);
  return Buffer.concat([uv(meta.length), meta, uv(0)]);
}
function pubBody() {
  const p = Buffer.concat([u64(5), Buffer.from('0123456789abcdef'), u16(0)]);
  const w = Buffer.concat([u64(9), u16(1), u64(1)]);
  const key = Buffer.concat([u32(2), Buffer.from('k1')]);
  const hs = Buffer.from([0]);
  const meta = Buffer.concat([fld(1, p), fld(3, w), fld(5, key), fld(7, hs)]);
  return Buffer.concat([uv(meta.length), meta, uv(1), Buffer.from('v')]);
}

function pullBody() {
  const gi = crypto.createHash('sha256').update('0123456789abcdef').digest().subarray(0, 16);
  const g = Buffer.concat([gi, u64(1), u64(1), u64(1), u64(1)]);
  const meta = Buffer.concat([fld(1, u16(1)), fld(3, g), fld(5, u32(1)), fld(7, u32(1024)), fld(9, u32(0))]);
  return Buffer.concat([uv(meta.length), meta, uv(0)]);
}

function ackBody(dseq = 41, ddelivery = 9, pRaw = null, gRaw = null) {
  const p = pRaw ?? Buffer.concat([u64(5), Buffer.from('0123456789abcdef'), u16(0)]);
  const g = gRaw ?? Buffer.concat([Buffer.from('0123456789abcdef'), u64(1), u64(1), u64(1), u64(1)]);
  const one = Buffer.concat([u16(1), u64(dseq), u64(ddelivery)]);
  const meta = Buffer.concat([fld(1, u16(1)), fld(3, p), fld(5, g), fld(7, Buffer.from([0])), fld(9, one), fld(11, u16(0))]);
  return Buffer.concat([uv(meta.length), meta, uv(0)]);
}

function declareBody() {
  const name = Buffer.from('t1');
  const args = Buffer.concat([u16(2), name, u16(1), Buffer.from([1])]);
  const meta = Buffer.concat([fld(1, Buffer.from([1])), fld(3, Buffer.from('0123456789abcdef')), fld(5, u64(0)), fld(7, Buffer.concat([u32(args.length), args]))]);
  return Buffer.concat([uv(meta.length), meta, uv(0)]);
}

function subBody() {
  const meta = Buffer.concat([fld(1, u64(5)), fld(3, Buffer.from('0123456789abcdef')), fld(5, u16(65535)), fld(7, Buffer.concat([u16(16), Buffer.from('0123456789abcdef')])), fld(9, u64(1)), fld(11, Buffer.from([0])), fld(13, Buffer.from([0])), fld(15, Buffer.from([0])), fld(17, u32(256)), fld(19, u32(2097152))]);
  return Buffer.concat([uv(meta.length), meta, uv(0)]);
}

function creditBody(cc = 1, cb = 1) {
  const meta = Buffer.concat([fld(1, u16(1)), fld(3, u64(1)), fld(5, u64(1)), fld(7, u64(1)), fld(9, u64(1)), fld(11, Buffer.from([1])), fld(13, u32(cc)), fld(15, u32(cb))]);
  return Buffer.concat([uv(meta.length), meta, uv(0)]);
}
function frameWith(op, body) {
  const b = Buffer.alloc(10 + body.length);
  b.writeUInt32BE(6 + body.length, 0); b[4] = op; b[5] = 0; b.writeUInt32BE(1, 6); body.copy(b, 10);
  return b;
}
function frame(op) { return frameWith(op, Buffer.alloc(2)); }

function readUvar(buf, pos) {
  let v = 0, shift = 0, i = pos;
  while (true) {
    const b = buf[i++];
    v += (b & 0x7f) * Math.pow(2, shift);
    if ((b & 0x80) === 0) return [v, i];
    shift += 7;
    if (i - pos > 5) throw new Error('uvar overflow');
  }
}
function parseMsg(fr) {
  if (fr[4] !== 0x0a) throw new Error('not MSG: ' + fr[4].toString(16));
  if (fr.readUInt32BE(0) !== fr.length - 4) throw new Error('MSG length hdr=' + fr.readUInt32BE(0) + ' len=' + fr.length);
  const body = fr.subarray(10);
  const [mlen, p0] = readUvar(body, 0);
  const meta = body.subarray(p0, p0 + mlen);
  const [vlen, p1] = readUvar(body, p0 + mlen);
  const value = body.subarray(p1, p1 + vlen);
  const f = {};
  let q = 0;
  while (q < meta.length) {
    const [tag, q1] = readUvar(meta, q);
    const [sz, q2] = readUvar(meta, q1);
    f[tag] = meta.subarray(q2, q2 + sz);
    q = q2 + sz;
  }
  const d = f[7];
  const subs = f[1].readUInt16BE(0);
  const msgId = f[11].toString('hex');
  const klen = f[13].readUInt32BE(0);
  const key = f[13].subarray(4, 4 + klen);
  const did = { seq: Number(d.readBigUInt64BE(0)), delivery: Number(d.readBigUInt64BE(8)) };
  return { subscription: subs, seq: did.seq, delivery: did.delivery, messageId: msgId, key, value, pRaw: f[3], gRaw: f[5] };
}
function runSeq(seq) {
  return new Promise((resolve, reject) => {
    const c = net.connect(port, host);
    let idx = 0;
    let buf = Buffer.alloc(0);
    let ok = true;
    let lastMsg = null;
    c.on('connect', () => c.write(seq[0][0]));
    c.on('data', (d) => {
      buf = Buffer.concat([buf, d]);
      while (idx < seq.length) {
        if (buf.length >= 4 && buf[4] === 0x09) {
          const total9 = 4 + buf.readUInt32BE(0);
          if (buf.length < total9) break;
          buf = buf.subarray(total9);
          continue;
        }
        const want = seq[idx][1];
        let pass = false;
        if (want === 'MSG-FRAME') {
          if (buf.length < 4) break;
          const total = 4 + buf.readUInt32BE(0);
          if (buf.length < total) break;
          const fr = buf.subarray(0, total); buf = buf.subarray(total);
          try {
            lastMsg = parseMsg(fr);
            pass = fr[4] === 0x0a && lastMsg.value.toString() === 'v' && lastMsg.key.toString() === 'k1';
            seq[idx + 1][0] = frameWith(0x05, ackBody(lastMsg.seq, lastMsg.delivery, lastMsg.pRaw, lastMsg.gRaw));
            seq[idx + 2][0] = frameWith(0x0f, creditBody(1, fr.length));
            console.log('PASS msg seq=' + lastMsg.seq + ' delivery=' + lastMsg.delivery + ' message_id=' + lastMsg.messageId + ' key=' + lastMsg.key + ' value=' + lastMsg.value);
          } catch (e) { pass = false; console.log('FAIL MSG parse: ' + e.message); }
        } else {
          const j = buf.indexOf(0x0a);
          if (j < 0) break;
          const line = buf.subarray(0, j + 1).toString();
          buf = buf.subarray(j + 1);
          pass = line === want;
          console.log((pass ? 'PASS ' : 'FAIL ') + seq[idx][0][4].toString(16) + ' got ' + JSON.stringify(line));
        }
        if (!pass) ok = false;
        idx += 1;
        if (idx < seq.length) c.write(seq[idx][0]);
        else { c.end(); resolve(ok); return; }
      }
    });
    c.on('error', reject);
    setTimeout(() => reject(new Error('timeout')), 5000);
  });
}

const seq = [[frameWith(0x01, connectBody()), 'CONNECT-OK\n'], [frameWith(0x02, declareBody()), 'DECLARE-OK\n'], [frameWith(0x04, subBody()), 'SUB-OK\n'], [frameWith(0x03, pubBody()), 'PUB-OK\n'], [frameWith(0x0b, pullBody()), 'MSG-FRAME'], [frameWith(0x05, ackBody(0, 0)), 'ACK-OK\n'], [frameWith(0x0f, creditBody()), 'CREDIT-OK\n'], [frameWith(0x0b, pullBody()), 'EMPTY\n']];
const ok = await runSeq(seq);
console.log(ok ? 'single-machine driver: one-connection sequence PASS' : 'single-machine driver: one-connection sequence FAIL');
process.exit(ok ? 0 : 1);
