/// Body envelope: body = meta_len:uvar32 | meta | value_len:uvar32 | value.
/// Bounds: meta <= 65536, value <= 1048480. docs: D04/ADR-416.

///|
pub enum BodyError {
  BadUvar
  MetaTooLarge
  ValueTooLarge
  LengthMismatch
}

///|
pub enum BodyResult {
  Body(BytesView, BytesView)
  BodyInvalid(BodyError)
}

///|
pub fn parse_body(body : BytesView) -> BodyResult {
  match decode_uvar32(body) {
    UvarInvalid(_) => BodyInvalid(BadUvar)
    Uvar(meta_len, n) => {
      if meta_len > 65536U { return BodyInvalid(MetaTooLarge) }
      let after_meta = n + meta_len.reinterpret_as_int()
      if after_meta > body.length() { return BodyInvalid(LengthMismatch) }
      match decode_uvar32(body[after_meta:]) {
        UvarInvalid(_) => BodyInvalid(BadUvar)
        Uvar(value_len, m) => {
          if value_len > 1048480U { return BodyInvalid(ValueTooLarge) }
          let end = after_meta + m + value_len.reinterpret_as_int()
          if end != body.length() { return BodyInvalid(LengthMismatch) }
          Body(body[n:after_meta], body[after_meta + m:end])
        }
      }
    }
  }
}
