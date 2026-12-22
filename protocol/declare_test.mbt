///|
fn declare_body() -> Bytes {
  let a = cjoin([cu16(2U), b"t1", cu16(4U), b"\x01"])
  let argsb = cjoin([cu32(a.length().reinterpret_as_uint()), a])
  let meta = cjoin([cfield(1U, b"\x01"), cfield(3U, b"0123456789abcdef"), cfield(5U, cu64(7UL)), cfield(7U, argsb)])
  cjoin([@protocol.encode_uvar32(meta.length().reinterpret_as_uint()), meta, @protocol.encode_uvar32(0U)])
}

///|
test "DECLARE action1 TOPIC_CREATE args decode" {
  match @protocol.parse_declare(declare_body()[:]) {
    @protocol.Declare(r) => {
      assert_eq(r.action, 1U); assert_eq(r.expected_revision, 7U)
      assert_eq(r.topic_name.length(), 2); assert_eq(r.partitions, 4U); assert_eq(r.durability, 1U)
    }
    _ => fail("expected Declare")
  }
}

///|
test "DECLARE action1 zero partitions is rejected" {
  let a = cjoin([cu16(2U), b"t1", cu16(0U), b"\x01"])
  let argsb = cjoin([cu32(a.length().reinterpret_as_uint()), a])
  let meta = cjoin([cfield(1U, b"\x01"), cfield(3U, b"0123456789abcdef"), cfield(5U, cu64(7UL)), cfield(7U, argsb)])
  let b = cjoin([@protocol.encode_uvar32(meta.length().reinterpret_as_uint()), meta, @protocol.encode_uvar32(0U)])
  match @protocol.parse_declare(b[:]) {
    @protocol.DeclareInvalid(_) => ()
    _ => fail("expected invalid")
  }
}
