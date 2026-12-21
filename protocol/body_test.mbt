///|
fn body_bytes(meta : Bytes, value : Bytes) -> Bytes {
  let a : Array[Byte] = []
  for b in @protocol.encode_uvar32(meta.length().reinterpret_as_uint()) { a.push(b) }
  for b in meta { a.push(b) }
  for b in @protocol.encode_uvar32(value.length().reinterpret_as_uint()) { a.push(b) }
  for b in value { a.push(b) }
  Bytes::from_array(a)
}

///|
test "body envelope splits meta and value" {
  let b = body_bytes(b"\x01\x02", b"abc")
  match @protocol.parse_body(b[:]) {
    @protocol.Body(meta, value) => {
      assert_eq(meta.length(), 2)
      assert_eq(meta[0], b'\x01')
      assert_eq(value.length(), 3)
      assert_eq(value[0], b'a')
    }
    _ => fail("expected Body")
  }
}

///|
test "body envelope rejects meta/value bound and mismatch" {
  match @protocol.parse_body(@protocol.encode_uvar32(65537U)[:]) {
    @protocol.BodyInvalid(@protocol.MetaTooLarge) => ()
    _ => fail("expected MetaTooLarge")
  }
  let b2 = @protocol.encode_uvar32(0U) + @protocol.encode_uvar32(1048481U)
  match @protocol.parse_body(b2[:]) {
    @protocol.BodyInvalid(@protocol.ValueTooLarge) => ()
    _ => fail("expected ValueTooLarge")
  }
  let b3 = @protocol.encode_uvar32(1U) + b"\x01" + @protocol.encode_uvar32(1U)
  match @protocol.parse_body(b3[:]) {
    @protocol.BodyInvalid(@protocol.LengthMismatch) => ()
    _ => fail("expected LengthMismatch")
  }
}
