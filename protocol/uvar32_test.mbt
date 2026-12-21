///|
test "uvar32 round trips and boundary values" {
  assert_eq(@protocol.encode_uvar32(0U), b"\x00")
  assert_eq(@protocol.encode_uvar32(127U), b"\x7f")
  assert_eq(@protocol.encode_uvar32(128U), b"\x80\x01")
  assert_eq(@protocol.encode_uvar32(16383U), b"\xff\x7f")
  assert_eq(@protocol.encode_uvar32(16384U), b"\x80\x80\x01")
  match @protocol.decode_uvar32(b"\x80\x01"[:]) {
    @protocol.Uvar(v, n) => { assert_eq(v, 128U); assert_eq(n, 2) }
    _ => fail("expected 128")
  }
}

///|
test "uvar32 rejects overlong, overflow and truncated forms" {
  match @protocol.decode_uvar32(b"\x80\x00"[:]) {
    @protocol.UvarInvalid(@protocol.NotMinimal) => ()
    _ => fail("expected NotMinimal")
  }
  match @protocol.decode_uvar32(b"\xff\xff\xff\xff\x10"[:]) {
    @protocol.UvarInvalid(@protocol.Overflow) => ()
    _ => fail("expected Overflow")
  }
  match @protocol.decode_uvar32(b"\x80"[:]) {
    @protocol.UvarInvalid(@protocol.Truncated) => ()
    _ => fail("expected Truncated")
  }
}
