///|
fn cat_bytes(parts : Array[Bytes]) -> Bytes {
  let a : Array[Byte] = []
  for p in parts { for b in p { a.push(b) } }
  Bytes::from_array(a)
}

///|
test "meta TLV parses ascending fields" {
  let m = cat_bytes([@protocol.encode_uvar32(1U), @protocol.encode_uvar32(2U), b"\xaa\xbb", @protocol.encode_uvar32(5U), @protocol.encode_uvar32(1U), b"\xcc"])
  match @protocol.parse_meta(m[:]) {
    @protocol.Meta(fs) => {
      assert_eq(fs.length(), 2)
      assert_eq(fs[0].tag, 1U)
      assert_eq(fs[0].data.length(), 2)
      assert_eq(fs[1].tag, 5U)
    }
    _ => fail("expected Meta")
  }
}

///|
test "meta TLV rejects out of order and out of bound fields" {
  let badorder = cat_bytes([@protocol.encode_uvar32(5U), @protocol.encode_uvar32(1U), b"x", @protocol.encode_uvar32(1U), @protocol.encode_uvar32(1U), b"y"])
  match @protocol.parse_meta(badorder[:]) {
    @protocol.MetaInvalid(@protocol.TagOrder) => ()
    _ => fail("expected TagOrder")
  }
  let badbound = cat_bytes([@protocol.encode_uvar32(1U), @protocol.encode_uvar32(100U), b"x"])
  match @protocol.parse_meta(badbound[:]) {
    @protocol.MetaInvalid(@protocol.FieldOutOfBound) => ()
    _ => fail("expected FieldOutOfBound")
  }
}
