/// Record batch format for the DATA log: docs/05 §2.1 subset (v3 fixed header
/// plus record area, codec 0 only). This is the first durable-record slice:
/// pure encode/decode and CRC32C, not the Store yet.

///|
pub const BATCH_HEADER_LEN : Int = 64

///|
pub const RECORD_FIXED_LEN : Int = 52

///|
pub const MAX_BATCH_BYTES : Int = 1048576

///|
pub(all) struct RecordDraft {
  message_id : Bytes
  visible_time : UInt64
  append_time : UInt64
  producer_seq : UInt64
  key : Bytes
  headers : Bytes
  value : Bytes
}

///|
pub(all) struct BatchMeta {
  base_offset : UInt64
  producer_epoch : UInt
  first_timestamp : UInt64
  max_timestamp : UInt64
  producer_id : UInt64
  first_sequence : UInt64
  leader_epoch : UInt64
}

///|
pub enum BatchError {
  BadLength
  BadFormat
  BadCodec
  BadCount
  BadCrc
  BadRecord
  BadOffset
}

///|
pub enum BatchResult {
  Batch(DecodedBatch)
  BatchInvalid(BatchError)
}

///|
pub(all) struct DecodedBatch {
  meta : BatchMeta
  records : Array[RecordDraft]
}

///|
pub fn crc32c(data : BytesView) -> UInt {
  let mut crc = 0xFFFFFFFFU
  let mut i = 0
  while i < data.length() {
    crc = crc ^ data[i].to_uint()
    let mut j = 0
    while j < 8 {
      if (crc & 1U) != 0U {
        crc = (crc >> 1) ^ 0x82F63B78U
      } else {
        crc = crc >> 1
      }
      j = j + 1
    }
    i = i + 1
  }
  crc ^ 0xFFFFFFFFU
}

///|
fn append_bytes(out : Array[Byte], src : BytesView) -> Unit {
  let mut i = 0
  while i < src.length() {
    out.push(src[i])
    i = i + 1
  }
}

///|
fn push_u16(out : Array[Byte], v : UInt) -> Unit {
  out.push((v >> 8).to_byte())
  out.push(v.to_byte())
}

///|
fn push_u32(out : Array[Byte], v : UInt) -> Unit {
  out.push((v >> 24).to_byte())
  out.push((v >> 16).to_byte())
  out.push((v >> 8).to_byte())
  out.push(v.to_byte())
}

///|
fn push_u64(out : Array[Byte], v : UInt64) -> Unit {
  push_u32(out, (v >> 32).to_uint())
  push_u32(out, v.to_uint())
}

///|
fn read_u16(d : BytesView, o : Int) -> UInt {
  (d[o].to_uint() << 8) | d[o + 1].to_uint()
}

///|
fn read_u32(d : BytesView, o : Int) -> UInt {
  (d[o].to_uint() << 24) | (d[o + 1].to_uint() << 16) | (d[o + 2].to_uint() << 8) | d[o + 3].to_uint()
}

///|
fn read_u64(d : BytesView, o : Int) -> UInt64 {
  (read_u32(d, o).to_uint64() << 32) | read_u32(d, o + 4).to_uint64()
}

///|
fn encode_record(r : RecordDraft) -> Array[Byte] {
  let out : Array[Byte] = []
  let rec_len = RECORD_FIXED_LEN + r.key.length() + r.headers.length() + r.value.length()
  push_u32(out, rec_len.reinterpret_as_uint())
  append_bytes(out, r.message_id[:])
  push_u64(out, r.visible_time)
  push_u64(out, r.append_time)
  push_u64(out, r.producer_seq)
  push_u16(out, r.key.length().reinterpret_as_uint())
  push_u16(out, r.headers.length().reinterpret_as_uint())
  push_u32(out, r.value.length().reinterpret_as_uint())
  append_bytes(out, r.key[:])
  append_bytes(out, r.headers[:])
  append_bytes(out, r.value[:])
  out
}

///|
pub fn encode_batch(meta : BatchMeta, records : Array[RecordDraft]) -> Bytes {
  let body : Array[Byte] = []
  let mut i = 0
  while i < records.length() {
    append_bytes(body, Bytes::from_array(encode_record(records[i]))[:])
    i = i + 1
  }
  let out : Array[Byte] = []
  let total = BATCH_HEADER_LEN + body.length()
  push_u64(out, meta.base_offset)
  push_u32(out, total.reinterpret_as_uint())
  out.push(3)
  out.push(0)
  push_u16(out, meta.producer_epoch)
  push_u32(out, 0U)
  push_u32(out, records.length().reinterpret_as_uint())
  push_u64(out, meta.first_timestamp)
  push_u64(out, meta.max_timestamp)
  push_u64(out, meta.producer_id)
  push_u64(out, meta.first_sequence)
  push_u64(out, meta.leader_epoch)
  append_bytes(out, Bytes::from_array(body)[:])
  let crc = crc32c(Bytes::from_array(out)[:])
  out[16] = ((crc >> 24) & 0xFFU).to_byte()
  out[17] = ((crc >> 16) & 0xFFU).to_byte()
  out[18] = ((crc >> 8) & 0xFFU).to_byte()
  out[19] = (crc & 0xFFU).to_byte()
  Bytes::from_array(out)
}

///|
pub fn decode_batch(data : BytesView) -> BatchResult {
  if data.length() < BATCH_HEADER_LEN { return BatchInvalid(BadLength) }
  let total = read_u32(data, 8).reinterpret_as_int()
  if total != data.length() || total > MAX_BATCH_BYTES { return BatchInvalid(BadLength) }
  if data[12] != b'\x03' { return BatchInvalid(BadFormat) }
  if data[13] != b'\x00' { return BatchInvalid(BadCodec) }
  let count = read_u32(data, 20).reinterpret_as_int()
  if count < 1 || count > 65535 { return BatchInvalid(BadCount) }
  let want = read_u32(data, 16)
  let copy : Array[Byte] = []
  let mut k = 0
  while k < data.length() {
    copy.push(data[k])
    k = k + 1
  }
  copy[16] = b'\x00'
  copy[17] = b'\x00'
  copy[18] = b'\x00'
  copy[19] = b'\x00'
  if crc32c(Bytes::from_array(copy)[:]) != want { return BatchInvalid(BadCrc) }
  let records : Array[RecordDraft] = []
  let mut o = BATCH_HEADER_LEN
  let mut i = 0
  while i < count {
    if o + 4 > data.length() { return BatchInvalid(BadRecord) }
    let rec_len = read_u32(data, o).reinterpret_as_int()
    if rec_len < RECORD_FIXED_LEN || o + rec_len > data.length() { return BatchInvalid(BadRecord) }
    let r = data[o + 4:o + rec_len]
    let key_len = read_u16(r, 40).reinterpret_as_int()
    let headers_len = read_u16(r, 42).reinterpret_as_int()
    let value_len = read_u32(r, 44).reinterpret_as_int()
    if RECORD_FIXED_LEN + key_len + headers_len + value_len != rec_len { return BatchInvalid(BadRecord) }
    records.push({
      message_id: r[0:16].to_owned(),
      visible_time: read_u64(r, 16),
      append_time: read_u64(r, 24),
      producer_seq: read_u64(r, 32),
      key: r[48:48 + key_len].to_owned(),
      headers: r[48 + key_len:48 + key_len + headers_len].to_owned(),
      value: r[48 + key_len + headers_len:48 + key_len + headers_len + value_len].to_owned(),
    })
    o = o + rec_len
    i = i + 1
  }
  if o != data.length() { return BatchInvalid(BadRecord) }
  Batch({
    meta: {
      base_offset: read_u64(data, 0),
      producer_epoch: read_u16(data, 14),
      first_timestamp: read_u64(data, 24),
      max_timestamp: read_u64(data, 32),
      producer_id: read_u64(data, 40),
      first_sequence: read_u64(data, 48),
      leader_epoch: read_u64(data, 56),
    },
    records,
  })
}
///|
pub enum BatchesResult {
  Batches(Array[DecodedBatch])
  BatchesInvalid(BatchError)
}

///|
pub fn decode_batches(data : BytesView) -> BatchesResult {
  let out : Array[DecodedBatch] = []
  let mut o = 0
  let mut expect = 0UL
  while o < data.length() {
    if o + BATCH_HEADER_LEN > data.length() { return BatchesInvalid(BadLength) }
    let total = read_u32(data, o + 8).reinterpret_as_int()
    if total < BATCH_HEADER_LEN || o + total > data.length() { return BatchesInvalid(BadLength) }
    match decode_batch(data[o:o + total]) {
      Batch(b) => {
        if b.meta.base_offset != expect { return BatchesInvalid(BadOffset) }
        out.push(b)
        expect = expect + b.records.length().to_uint64()
        o = o + total
      }
      BatchInvalid(e) => return BatchesInvalid(e)
    }
  }
  Batches(out)
}