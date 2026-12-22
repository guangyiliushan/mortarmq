import net from 'node:net';
const [host,port]=(process.argv[2]||'127.0.0.1:18132').split(':');
function uv(v){const a=[];while(v>=0x80){a.push((v&0x7f)|0x80);v=Math.floor(v/128)}a.push(v);return Buffer.from(a)}
function u16(v){const b=Buffer.alloc(2);b.writeUInt16BE(v);return b}
function u32(v){const b=Buffer.alloc(4);b.writeUInt32BE(v);return b}
function u64(v){const b=Buffer.alloc(8);b.writeBigUInt64BE(BigInt(v));return b}
function fld(t,d){return Buffer.concat([uv(t),uv(d.length),d])}
function connectBody(tok){const meta=Buffer.concat([fld(1,Buffer.from([1])),fld(3,u64(7)),fld(5,u64(0)),fld(7,Buffer.concat([u32(tok.length),Buffer.from(tok)])),fld(9,Buffer.concat([u16(1),Buffer.from('a')])),fld(11,Buffer.concat([u16(1),Buffer.from('n')])),fld(13,u16(2)),fld(15,u16(1)),fld(17,u32(1024)),fld(19,u32(256))]);return Buffer.concat([uv(meta.length),meta,uv(0)])}
function frameWith(op,body){const b=Buffer.alloc(10+body.length);b.writeUInt32BE(6+body.length,0);b[4]=op;b[5]=0;b.writeUInt32BE(1,6);body.copy(b,10);return b}
const c=net.connect(Number(port),host);let buf='';let sent=false;
c.on('connect',()=>c.write(frameWith(1,connectBody('bad'))));
c.on('data',d=>{buf+=d.toString();if(!sent&&buf.includes('\n')){sent=true;console.log('got '+JSON.stringify(buf.split('\n')[0]+'\n'));console.log(buf.startsWith('CONNECT-BAD\n')?'auth-negative PASS':'auth-negative FAIL');c.end();process.exit(buf.startsWith('CONNECT-BAD\n')?0:1)}});
c.on('error',e=>{console.error(e);process.exit(1)});setTimeout(()=>process.exit(1),5000);