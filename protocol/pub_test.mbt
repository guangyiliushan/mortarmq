///|
fn pub_body() -> Bytes {
  let p = cjoin([cu64(5UL), b"0123456789abcdef", cu16(0U)])
  let w = cjoin([cu64(9UL), cu16(1U), cu64(1UL)])
  let k = cjoin([cu32(2U), b"k1"])
  let hs = b"\x00"
  let meta = cjoin([cfield(1U, p), cfield(3U, w), cfield(5U, k), cfield(7U, hs)])
  cjoin([@protocol.encode_uvar32(meta.length().reinterpret_as_uint()), meta, @protocol.encode_uvar32(0U)])
}

///|
test "PUB fields decode from the meta table" {
  match @protocol.parse_pub(pub_body()[:]) {
    @protocol.Pub(r) => {
      assert_eq(r.topic, 5U)
      assert_eq(r.partition, 0U)
      assert_eq(r.producer, 9U)
      assert_eq(r.epoch, 1U)
      assert_eq(r.sequence, 1U)
      assert_eq(r.key.length(), 2)
      assert_eq(r.header_count, 0U)
      assert_eq(r.value.length(), 0)
    }
    _ => fail("expected Pub")
  }
}

///|
test "PUB rejects a broken header count slice" {
  let p = cjoin([cu64(5UL), b"0123456789abcdef", cu16(0U)])
  let w = cjoin([cu64(9UL), cu16(1U), cu64(1UL)])
  let k = cjoin([cu32(2U), b"k1"])
  let meta = cjoin([cfield(1U, p), cfield(3U, w), cfield(5U, k), cfield(7U, b"\x01")])
  let b = cjoin([@protocol.encode_uvar32(meta.length().reinterpret_as_uint()), meta, @protocol.encode_uvar32(0U)])
  match @protocol.parse_pub(b[:]) {
    @protocol.PubInvalid(_) => ()
    _ => fail("expected invalid")
  }
}
