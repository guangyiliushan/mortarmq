/// Single-machine strong commit witness: docs/05 §6.2 dual slot, 128 bytes.
/// This is the pure codec plus genesis; no slot rotation is wired yet.

///|
pub const WITNESS_BYTES : Int = 128

///|
pub(all) struct CommitWitness {
  slot : Byte
  generation : UInt64
  log_id : Bytes
  commit_end : UInt64
  applied_end : UInt64
  visible_tail : UInt64
  segment_generation : UInt64
  end_byte : UInt64
  prefix_hash : Bytes
}

///|
pub enum WitnessError {
  BadLength
  BadMagic
  BadFormat
  BadReserved
  BadCrc
  BadField
}

///|
pub enum WitnessResult {
  Witness(CommitWitness)
  WitnessInvalid(WitnessError)
}

///|
fn wpush_u16(out : Array[Byte], v : UInt) -> Unit {
  out.push((v >> 8).to_byte())
  out.push(v.to_byte())
}

///|
fn wpush_u32(out : Array[Byte], v : UInt) -> Unit {
  out.push((v >> 24).to_byte())
  out.push((v >> 16).to_byte())
  out.push((v >> 8).to_byte())
  out.push(v.to_byte())
}

///|
fn wpush_u64(out : Array[Byte], v : UInt64) -> Unit {
  wpush_u32(out, (v >> 32).to_uint())
  wpush_u32(out, v.to_uint())
}

///|
fn wread_u16(d : BytesView, o : Int) -> UInt {
  (d[o].to_uint() << 8) | d[o + 1].to_uint()
}

///|
fn wread_u32(d : BytesView, o : Int) -> UInt {
  (d[o].to_uint() << 24) | (d[o + 1].to_uint() << 16) | (d[o + 2].to_uint() << 8) | d[o + 3].to_uint()
}

///|
fn wread_u64(d : BytesView, o : Int) -> UInt64 {
  (wread_u32(d, o).to_uint64() << 32) | wread_u32(d, o + 4).to_uint64()
}

///|
pub fn witness_initial(slot : Byte) -> CommitWitness {
  // prefix_hash = SHA-256 of the empty string (docs/05 §6.2 genesis).
  let empty_sha : Bytes = b"\xe3\xb0\xc4\x42\x98\xfc\x1c\x14\x9a\xfb\xf4\xc8\x99\x6f\xb9\x24\x27\xae\x41\xe4\x64\x9b\x93\x4c\xa4\x95\x99\x1b\x78\x52\xb8\x55"
  { slot, generation: 0UL, log_id: Bytes::makei(32, _ => b'\x00'), commit_end: 1UL, applied_end: 1UL, visible_tail: 0UL, segment_generation: 0UL, end_byte: 0UL, prefix_hash: empty_sha }
}

///|
pub fn encode_witness(w : CommitWitness) -> Bytes {
  let out : Array[Byte] = []
  out.push(b'M')
  out.push(b'M')
  out.push(b'Q')
  out.push(b'S')
  wpush_u16(out, 3U)
  out.push(w.slot)
  out.push(0)
  wpush_u64(out, w.generation)
  for b in w.log_id { out.push(b) }
  wpush_u64(out, w.commit_end)
  wpush_u64(out, w.applied_end)
  wpush_u64(out, w.visible_tail)
  wpush_u64(out, w.segment_generation)
  wpush_u64(out, w.end_byte)
  for b in w.prefix_hash { out.push(b) }
  wpush_u32(out, 0U)
  wpush_u32(out, 0U)
  let crc = crc32c(Bytes::from_array(out)[:])
  out[120] = ((crc >> 24) & 0xFFU).to_byte()
  out[121] = ((crc >> 16) & 0xFFU).to_byte()
  out[122] = ((crc >> 8) & 0xFFU).to_byte()
  out[123] = (crc & 0xFFU).to_byte()
  Bytes::from_array(out)
}

///|
pub fn decode_witness(data : BytesView) -> WitnessResult {
  if data.length() != WITNESS_BYTES { return WitnessInvalid(BadLength) }
  if data[0] != b'M' || data[1] != b'M' || data[2] != b'Q' || data[3] != b'S' { return WitnessInvalid(BadMagic) }
  if wread_u16(data, 4) != 3U { return WitnessInvalid(BadFormat) }
  if data[6] > 1 { return WitnessInvalid(BadField) }
  if data[7] != 0 || data[124] != 0 || data[125] != 0 || data[126] != 0 || data[127] != 0 { return WitnessInvalid(BadReserved) }
  if data[16:48].length() != 32 || data[88:120].length() != 32 { return WitnessInvalid(BadField) }
  let copy : Array[Byte] = []
  let mut i = 0
  while i < data.length() {
    copy.push(data[i])
    i = i + 1
  }
  let want = wread_u32(data, 120)
  copy[120] = b'\x00'
  copy[121] = b'\x00'
  copy[122] = b'\x00'
  copy[123] = b'\x00'
  if crc32c(Bytes::from_array(copy)[:]) != want { return WitnessInvalid(BadCrc) }
  Witness({
    slot: data[6],
    generation: wread_u64(data, 8),
    log_id: data[16:48].to_owned(),
    commit_end: wread_u64(data, 48),
    applied_end: wread_u64(data, 56),
    visible_tail: wread_u64(data, 64),
    segment_generation: wread_u64(data, 72),
    end_byte: wread_u64(data, 80),
    prefix_hash: data[88:120].to_owned(),
  })
}
///|
/// docs/05 §6.2: same-generation dual slots must agree except slot (and CRC).
pub fn same_witness_content(a : CommitWitness, b : CommitWitness) -> Bool {
  a.generation == b.generation &&
  a.log_id == b.log_id &&
  a.commit_end == b.commit_end &&
  a.applied_end == b.applied_end &&
  a.visible_tail == b.visible_tail &&
  a.segment_generation == b.segment_generation &&
  a.end_byte == b.end_byte &&
  a.prefix_hash == b.prefix_hash
}