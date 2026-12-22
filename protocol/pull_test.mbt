///|
fn pull_body() -> Bytes {
  let g = cjoin([b"0123456789abcdef", cu64(1UL), cu64(1UL), cu64(1UL), cu64(1UL)])
  let meta = cjoin([cfield(1U, cu16(1U)), cfield(3U, g), cfield(5U, cu32(1U)), cfield(7U, cu32(1024U)), cfield(9U, cu32(0U))])
  cjoin([@protocol.encode_uvar32(meta.length().reinterpret_as_uint()), meta, @protocol.encode_uvar32(0U)])
}

///|
test "PULL fields decode from the meta table" {
  match @protocol.parse_pull(pull_body()[:]) {
    @protocol.Pull(r) => {
      assert_eq(r.subscription, 1U); assert_eq(r.max_count, 1U)
      assert_eq(r.max_bytes, 1024U); assert_eq(r.wait_ms, 0U)
      assert_eq(r.member_id, 1U); assert_eq(r.group_instance.length(), 16)
    }
    _ => fail("expected Pull")
  }
}

///|
test "PULL rejects wait_ms above 5000" {
  let g = cjoin([b"0123456789abcdef", cu64(1UL), cu64(1UL), cu64(1UL), cu64(1UL)])
  let meta = cjoin([cfield(1U, cu16(1U)), cfield(3U, g), cfield(5U, cu32(1U)), cfield(7U, cu32(1024U)), cfield(9U, cu32(5001U))])
  let b = cjoin([@protocol.encode_uvar32(meta.length().reinterpret_as_uint()), meta, @protocol.encode_uvar32(0U)])
  match @protocol.parse_pull(b[:]) {
    @protocol.PullInvalid(_) => ()
    _ => fail("expected invalid")
  }
}
