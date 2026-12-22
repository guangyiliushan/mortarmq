///|
fn cjoin(parts : Array[Bytes]) -> Bytes {
  let out : Array[Byte] = []
  for p in parts { for b in p { out.push(b) } }
  Bytes::from_array(out)
}

///|
fn cu16(v : UInt) -> Bytes { Bytes::makei(2, i => (v >> ((1 - i) * 8)).to_byte()) }
fn cu32(v : UInt) -> Bytes { Bytes::makei(4, i => (v >> ((3 - i) * 8)).to_byte()) }
fn cu64(v : UInt64) -> Bytes { Bytes::makei(8, i => (v >> ((7 - i) * 8)).to_byte()) }

///|
fn cfield(tag : UInt, data : Bytes) -> Bytes {
  cjoin([@protocol.encode_uvar32(tag), @protocol.encode_uvar32(data.length().reinterpret_as_uint()), data])
}

///|
fn connect_body() -> Bytes {
  let meta = cjoin([
    cfield(1U, b"\x01"),
    cfield(3U, cu64(7UL)),
    cfield(5U, cu64(0UL)),
    cfield(7U, cjoin([cu32(3U), b"tok"])),
    cfield(9U, cjoin([cu16(1U), b"a"])),
    cfield(11U, cjoin([cu16(1U), b"n"])),
    cfield(13U, cu16(2U)),
    cfield(15U, cu16(1U)),
    cfield(17U, cu32(1024U)),
    cfield(19U, cu32(256U)),
  ])
  cjoin([@protocol.encode_uvar32(meta.length().reinterpret_as_uint()), meta, @protocol.encode_uvar32(0U)])
}

///|
test "CONNECT fields decode from the meta table" {
  match @protocol.parse_connect(connect_body()[:]) {
    @protocol.Connect(r) => {
      assert_eq(r.version, 1U); assert_eq(r.requested, 7U); assert_eq(r.n, 2U)
      assert_eq(r.c, 1U); assert_eq(r.bytes, 1024U); assert_eq(r.control_bytes, 256U)
      assert_eq(r.token.length(), 3); assert_eq(r.tenant.length(), 1)
    }
    _ => fail("expected Connect")
  }
}

///|
test "CONNECT with a missing field or non-empty value is rejected" {
  let b = connect_body()[:2]
  match @protocol.parse_connect(b) {
    @protocol.ConnectInvalid(_) => ()
    _ => fail("expected invalid")
  }
  let whole = connect_body()
  let bad = cjoin([whole, b"x"])
  match @protocol.parse_connect(bad[:]) {
    @protocol.ConnectInvalid(_) => ()
    _ => fail("expected invalid")
  }
}
