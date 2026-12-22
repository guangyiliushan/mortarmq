/// Snapshot bytes for the group ACK ledger: ack_floor U64, settled_floor U64,
/// claimed_count U32, then claimed U64 values. Read helpers are local.

///|
fn ls_push_u32(out : Array[Byte], v : UInt) -> Unit {
  out.push((v >> 24).to_byte())
  out.push((v >> 16).to_byte())
  out.push((v >> 8).to_byte())
  out.push(v.to_byte())
}

///|
fn ls_push_u64(out : Array[Byte], v : UInt64) -> Unit {
  ls_push_u32(out, (v >> 32).to_uint())
  ls_push_u32(out, v.to_uint())
}

///|
fn ls_read_u32(d : BytesView, o : Int) -> UInt {
  (d[o].to_uint() << 24) | (d[o + 1].to_uint() << 16) | (d[o + 2].to_uint() << 8) | d[o + 3].to_uint()
}

///|
fn ls_read_u64(d : BytesView, o : Int) -> UInt64 {
  (ls_read_u32(d, o).to_uint64() << 32) | ls_read_u32(d, o + 4).to_uint64()
}

///|
pub enum LedgerSnapshotResult {
  LedgerSnapshot(AckLedger)
  LedgerSnapshotInvalid
}

///|
pub fn encode_ledger_snapshot(l : AckLedger) -> Bytes {
  let out : Array[Byte] = []
  ls_push_u64(out, l.ack_floor())
  ls_push_u64(out, l.settled_floor())
  ls_push_u64(out, l.version())
  let claimed = l.claimed_list()
  ls_push_u32(out, claimed.length().reinterpret_as_uint())
  for c in claimed { ls_push_u64(out, c) }
  Bytes::from_array(out)
}

///|
pub fn decode_ledger_snapshot(data : BytesView, start : UInt64) -> LedgerSnapshotResult {
  if data.length() < 28 { return LedgerSnapshotInvalid }
  let af = ls_read_u64(data, 0)
  let sf = ls_read_u64(data, 8)
  let ver = ls_read_u64(data, 16)
  let n = ls_read_u32(data, 24).reinterpret_as_int()
  if n < 0 || 28 + n * 8 != data.length() { return LedgerSnapshotInvalid }
  let l = AckLedger::new(start)
  let mut i = start
  while i <= af {
    ignore(l.claim(i))
    ignore(l.ack(i))
    i = i + 1UL
  }
  if l.ack_floor() != af || l.settled_floor() != sf { return LedgerSnapshotInvalid }
  let mut k = 0
  while k < n {
    ignore(l.claim(ls_read_u64(data, 28 + k * 8)))
    k = k + 1
  }
  l.set_version(ver)
  LedgerSnapshot(l)
}