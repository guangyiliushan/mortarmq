///|
fn sub_body() -> Bytes {
  let meta = cjoin([
    cfield(1U, cu64(5UL)), cfield(3U, b"0123456789abcdef"), cfield(5U, cu16(65535U)),
    cfield(7U, cjoin([cu16(2U), b"g1"])), cfield(9U, cu64(1UL)),
    cfield(11U, b"\x00"), cfield(13U, b"\x00"), cfield(15U, b"\x00"),
    cfield(17U, cu32(256U)), cfield(19U, cu32(2097152U)),
  ])
  cjoin([@protocol.encode_uvar32(meta.length().reinterpret_as_uint()), meta, @protocol.encode_uvar32(0U)])
}

///|
test "SUB fields decode with partition FFFF and dual window" {
  match @protocol.parse_sub(sub_body()[:]) {
    @protocol.Sub(r) => {
      assert_eq(r.topic, 5U); assert_eq(r.partition, 65535U)
      assert_eq(r.group.length(), 2); assert_eq(r.credit_count, 256U); assert_eq(r.credit_bytes, 2097152U)
    }
    _ => fail("expected Sub")
  }
}

///|
test "SUB rejects a non-FFFF partition" {
  let meta = cjoin([cfield(1U, cu64(5UL)), cfield(3U, b"0123456789abcdef"), cfield(5U, cu16(1U)), cfield(7U, cjoin([cu16(2U), b"g1"])), cfield(9U, cu64(1UL)), cfield(11U, b"\x00"), cfield(13U, b"\x00"), cfield(15U, b"\x00"), cfield(17U, cu32(256U)), cfield(19U, cu32(2097152U))])
  let b = cjoin([@protocol.encode_uvar32(meta.length().reinterpret_as_uint()), meta, @protocol.encode_uvar32(0U)])
  match @protocol.parse_sub(b[:]) {
    @protocol.SubInvalid(_) => ()
    _ => fail("expected invalid")
  }
}
