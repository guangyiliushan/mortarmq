///|
test "CREDIT fields decode" {
  let meta = cjoin([cfield(1U, cu16(1U)), cfield(3U, cu64(1UL)), cfield(5U, cu64(1UL)), cfield(7U, cu64(1UL)), cfield(9U, cu64(1UL)), cfield(11U, b"\x01"), cfield(13U, cu32(1U)), cfield(15U, cu32(1U))])
  let b = cjoin([@protocol.encode_uvar32(meta.length().reinterpret_as_uint()), meta, @protocol.encode_uvar32(0U)])
  match @protocol.parse_credit(b[:]) {
    @protocol.Credit(r) => { assert_eq(r.subscription, 1U); assert_eq(r.mode, 1U); assert_eq(r.count, 1U); assert_eq(r.bytes, 1U) }
    _ => fail("expected Credit")
  }
}