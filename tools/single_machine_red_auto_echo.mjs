#!/usr/bin/env node
// Must-be-red R3: an in-process auto-echo server answers the driver sequence
// with no Store, no data.bin and no witness. Driver may PASS; reconcile must
// not be possible.
import net from 'node:net';

const port = 18200 + Math.floor(Math.random() * 500);
let firstPull = false;
const srv = net.createServer((sock) => {
  sock.on('data', (buf) => {
    const op = buf[4];
    let r = 'BAD-FRAME\n';
    if (op === 1) r = 'CONNECT-OK\n';
    else if (op === 2) r = 'DECLARE-OK\n';
    else if (op === 4) r = 'SUB-OK\n';
    else if (op === 3) r = 'PUB-OK\n';
    else if (op === 0x0b) { r = firstPull ? 'EMPTY\n' : 'MSG\n'; firstPull = true; }
    else if (op === 5) r = 'ACK-OK\n';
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