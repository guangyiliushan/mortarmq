///|
test "commit witness initial and round trip" {
  let w0 = @store_native.witness_initial(b'\x00')
  let b0 = @store_native.encode_witness(w0)
  assert_eq(b0.length(), 128)
  match @store_native.decode_witness(b0[:]) {
    @store_native.Witness(w) => {
      assert_eq(w.slot, b'\x00')
      assert_eq(w.generation, 0UL)
      assert_eq(w.commit_end, 1UL)
      assert_eq(w.applied_end, 1UL)
      assert_eq(w.visible_tail, 0UL)
      assert_eq(w.end_byte, 0UL)
      assert_eq(w.prefix_hash.length(), 32)
    }
    _ => fail("expected Witness")
  }
  let w : @store_native.CommitWitness = {
    slot: b'\x01',
    generation: 2UL,
    log_id: Bytes::makei(32, i => i.to_byte()),
    commit_end: 3UL,
    applied_end: 3UL,
    visible_tail: 2UL,
    segment_generation: 1UL,
    end_byte: 238UL,
    prefix_hash: Bytes::makei(32, i => (i + 1).to_byte()),
  }
  let b = @store_native.encode_witness(w)
  match @store_native.decode_witness(b[:]) {
    @store_native.Witness(x) => {
      assert_eq(x.slot, b'\x01')
      assert_eq(x.generation, 2UL)
      assert_eq(x.commit_end, 3UL)
      assert_eq(x.visible_tail, 2UL)
      assert_eq(x.end_byte, 238UL)
      assert_eq(x.log_id, w.log_id)
      assert_eq(x.prefix_hash, w.prefix_hash)
    }
    _ => fail("expected Witness")
  }
}

///|
test "commit witness rejects bad crc and bad magic" {
  let w = @store_native.witness_initial(b'\x00')
  let b = @store_native.encode_witness(w)
  let arr : Array[Byte] = []
  for x in b { arr.push(x) }
  arr[120] = b'\x00'
  match @store_native.decode_witness(Bytes::from_array(arr)[:]) {
    @store_native.WitnessInvalid(@store_native.BadCrc) => ()
    _ => fail("expected BadCrc")
  }
  let arr2 : Array[Byte] = []
  for x in b { arr2.push(x) }
  arr2[0] = b'X'
  match @store_native.decode_witness(Bytes::from_array(arr2)[:]) {
    @store_native.WitnessInvalid(@store_native.BadMagic) => ()
    _ => fail("expected BadMagic")
  }
}
///|
test "same-generation witness content ignores only slot" {
  let a = @store_native.witness_initial(b'\x00')
  let b = @store_native.witness_initial(b'\x01')
  assert_eq(@store_native.same_witness_content(a, b), true)
  let c : @store_native.CommitWitness = {
    slot: b'\x01', generation: 0UL, log_id: Bytes::makei(32, i => i.to_byte()),
    commit_end: 1UL, applied_end: 1UL, visible_tail: 0UL,
    segment_generation: 0UL, end_byte: 0UL, prefix_hash: Bytes::makei(32, i => i.to_byte()),
  }
  assert_eq(@store_native.same_witness_content(a, c), false)
}