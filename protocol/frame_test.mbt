///|
fn frame_of(len : UInt32, op : Byte, flags : Byte, rid : UInt32) -> Bytes {
  Bytes::makei(12, i => match i {
    0 => (len >> 24).to_byte()
    1 => (len >> 16).to_byte()
    2 => (len >> 8).to_byte()
    3 => len.to_byte()
    4 => op
    5 => flags
    6 => (rid >> 24).to_byte()
    7 => (rid >> 16).to_byte()
    8 => (rid >> 8).to_byte()
    9 => rid.to_byte()
    _ => b'\x00'
  })
}

///|
test "boundary: length 7 rejected, 8 accepted when complete" {
  let b7 = b"\x00\x00\x00\x07\x07\x00\x00\x00\x00\x01\x00\x00"
  match @protocol.decode_frame(b7[:]) {
    @protocol.Invalid(@protocol.BadLength) => ()
    _ => fail("expected BadLength")
  }
  let ok = frame_of(8U, b'\x07', b'\x00', 1U)
  match @protocol.decode_frame(ok) {
    @protocol.Full(v) => {
      assert_eq(v.op, b'\x07')
      assert_eq(v.frame_len, 12)
    }
    _ => fail("expected Full")
  }
}

///|
test "boundary: max and max+1" {
  let max = b"\x01\x00\x00\x00\x01\x00\x00\x00\x00\x01"
  match @protocol.decode_frame(max[:]) {
    @protocol.Need(n) => assert_eq(n, 16777210)
    _ => fail("expected Need for max header")
  }
  let over = b"\x01\x00\x00\x01"
  match @protocol.decode_frame(over[:]) {
    @protocol.Invalid(@protocol.BadLength) => ()
    _ => fail("expected BadLength")
  }
}

///|
test "every cut before the end is Need, never a Full frame" {
  let v = frame_of(8U, b'\x07', b'\x00', 1U)
  for cut in 0..<12 {
    match @protocol.decode_frame(v[:cut]) {
      @protocol.Full(_) => fail("half frame dispatched")
      _ => ()
    }
  }
  match @protocol.decode_frame(v[:]) {
    @protocol.Full(a) => assert_eq(a.frame_len, 12)
    _ => fail("expected Full at the exact end")
  }
}

///|
test "two concatenated frames: consume the first, then the remainder" {
  let v = frame_of(8U, b'\x07', b'\x00', 1U)
  let both = Bytes::makei(24, i => v[i % 12])
  match @protocol.decode_frame(both[:]) {
    @protocol.Full(a) => {
      assert_eq(a.frame_len, 12)
      match @protocol.decode_frame(both[a.frame_len:]) {
        @protocol.Full(b) => assert_eq(b.frame_len, 12)
        _ => fail("expected the second frame")
      }
    }
    _ => fail("expected the first frame")
  }
}

///|
test "unknown opcode and non-zero flags are rejected" {
  match @protocol.decode_frame(frame_of(8U, b'\x1B', b'\x00', 1U)[:]) {
    @protocol.Invalid(@protocol.UnknownOp) => ()
    _ => fail("expected UnknownOp")
  }
  match @protocol.decode_frame(frame_of(8U, b'\x07', b'\x01', 1U)[:]) {
    @protocol.Invalid(@protocol.BadFlags) => ()
    _ => fail("expected BadFlags")
  }
}
