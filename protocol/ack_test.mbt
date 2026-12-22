///|
fn ack_body(mode : UInt, flags : UInt, items : Bytes) -> Bytes {
  let p = cjoin([cu64(5UL), b"0123456789abcdef", cu16(0U)])
  let g = cjoin([b"0123456789abcdef", cu64(1UL), cu64(1UL), cu64(1UL), cu64(1UL)])
  let meta = cjoin([cfield(1U, cu16(1U)), cfield(3U, p), cfield(5U, g), cfield(7U, Bytes::makei(1, i => if i == 0 { mode.to_byte() } else { b'\x00' })), cfield(9U, items), cfield(11U, cu16(flags))])
  cjoin([@protocol.encode_uvar32(meta.length().reinterpret_as_uint()), meta, @protocol.encode_uvar32(0U)])
}

///|
test "ACK fields decode one D item" {
  let one = cjoin([cu16(1U), cu64(41UL), cu64(9UL)])
  match @protocol.parse_ack(ack_body(0U, 0U, one)[:]) {
    @protocol.Ack(r) => {
      assert_eq(r.subscription, 1U); assert_eq(r.topic, 5UL); assert_eq(r.mode, 0U)
      assert_eq(r.item_count, 1U); assert_eq(r.flags, 0U)
    }
    _ => fail("expected Ack")
  }
}

///|
test "ACK rejects zero items and empty-mode PROGRESS" {
  match @protocol.parse_ack(ack_body(0U, 0U, cu16(0U))[:]) {
    @protocol.AckInvalid(_) => ()
    _ => fail("expected invalid zero items")
  }
  let one = cjoin([cu16(1U), cu64(41UL), cu64(9UL)])
  match @protocol.parse_ack(ack_body(1U, 1U, one)[:]) {
    @protocol.AckInvalid(_) => ()
    _ => fail("expected invalid progress mode")
  }
}
