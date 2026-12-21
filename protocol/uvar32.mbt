/// uvar32: low-seven-bit groups first, at most five bytes, last group <= 0F,
/// shortest form required. docs: D04/ADR-416.

///|
pub enum UvarError {
  Truncated
  Overflow
  NotMinimal
}

///|
pub enum UvarResult {
  Uvar(UInt, Int32)
  UvarInvalid(UvarError)
}

///|
pub fn decode_uvar32(data : BytesView) -> UvarResult {
  let mut value = 0U
  let mut shift = 0
  let mut i = 0
  while i < data.length() && i < 5 {
    let b = data[i].to_uint()
    if i == 4 && (b & 0xF0U) != 0U { return UvarInvalid(Overflow) }
    value = value | ((b & 0x7FU) << shift)
    if (b & 0x80U) == 0U {
      if i > 0 && value < (1U << (7 * i)) { return UvarInvalid(NotMinimal) }
      return Uvar(value, i + 1)
    }
    shift = shift + 7
    i = i + 1
  }
  if i >= 5 { UvarInvalid(Overflow) } else { UvarInvalid(Truncated) }
}

///|
pub fn encode_uvar32(v : UInt) -> Bytes {
  let out : Array[Byte] = []
  let mut x = v
  while x >= 0x80U {
    out.push(((x & 0x7FU) | 0x80U).to_byte())
    x = x >> 7
  }
  out.push(x.to_byte())
  Bytes::from_array(out)
}
