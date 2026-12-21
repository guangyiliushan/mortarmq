/// Frame boundary decoder for protocol version 1.
/// fixed[10] = length:U32 | op:U8 | flags:U8 | request_id:U32,
/// length = 6 + body, range 8..16777216, flags must be 0.
/// Only frame boundary + registered operation numbers; no body field decode.
///
/// docs: D04/ADR-416; INV-02

///|
pub const FIXED_HEADER : Int32 = 10

///|
pub const MIN_LENGTH : UInt32 = 8

///|
pub const MAX_LENGTH : UInt32 = 16777216

///|
pub enum FrameError {
  BadLength
  BadFlags
  UnknownOp
}

///|
pub struct FrameView {
  op : Byte
  flags : Byte
  request_id : UInt32
  body : BytesView
  frame_len : Int32
}

///|
pub enum FrameResult {
  Need(Int32)
  Full(FrameView)
  Invalid(FrameError)
}

///|
fn read_u32_be(data : BytesView, offset : Int32) -> UInt32 {
  (data[offset].to_uint() << 24) +
  (data[offset + 1].to_uint() << 16) +
  (data[offset + 2].to_uint() << 8) +
  data[offset + 3].to_uint()
}

///|
pub fn decode_frame(data : BytesView) -> FrameResult {
  let available = data.length()
  if available < 4 {
    return Need(4 - available)
  }
  let length = read_u32_be(data, 0)
  if length < MIN_LENGTH || length > MAX_LENGTH {
    return Invalid(BadLength)
  }
  if available < FIXED_HEADER {
    return Need(FIXED_HEADER - available)
  }
  let op = data[4]
  if op < b'\x01' || op > b'\x1A' {
    return Invalid(UnknownOp)
  }
  if data[5] != b'\x00' {
    return Invalid(BadFlags)
  }
  let total = 4 + length.reinterpret_as_int()
  if available < total {
    return Need(total - available)
  }
  Full({
    op,
    flags: data[5],
    request_id: read_u32_be(data, 6),
    body: data[10:total],
    frame_len: total,
  })
}
