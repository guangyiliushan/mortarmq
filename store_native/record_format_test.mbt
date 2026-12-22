///|
test "crc32c check value" {
  assert_eq(@store_native.crc32c(b"123456789"[:]), 0xE3069283U)
}

///|
test "record batch round trip" {
  let mid : Bytes = b"\x00\x01\x02\x03\x04\x05\x06\x07\x08\x09\x0a\x0b\x0c\x0d\x0e\x0f"
  let r : @store_native.RecordDraft = {
    message_id: mid,
    visible_time: 1000UL,
    append_time: 900UL,
    producer_seq: 1UL,
    key: b"k1",
    headers: b"\x00",
    value: b"v",
  }
  let meta : @store_native.BatchMeta = {
    base_offset: 0UL,
    producer_epoch: 1U,
    first_timestamp: 900UL,
    max_timestamp: 1000UL,
    producer_id: 7UL,
    first_sequence: 1UL,
    leader_epoch: 1UL,
  }
  let bytes = @store_native.encode_batch(meta, [r])
  assert_eq(bytes.length(), 64 + 52 + 2 + 1 + 1)
  match @store_native.decode_batch(bytes[:]) {
    @store_native.Batch(b) => {
      assert_eq(b.records.length(), 1)
      assert_eq(b.meta.base_offset, 0UL)
      assert_eq(b.meta.first_timestamp, 900UL)
      assert_eq(b.records[0].message_id, mid)
      assert_eq(b.records[0].visible_time, 1000UL)
      assert_eq(b.records[0].producer_seq, 1UL)
      assert_eq(b.records[0].key, b"k1")
      assert_eq(b.records[0].value, b"v")
    }
    _ => fail("expected Batch")
  }
}

///|
test "record batch rejects a corrupted crc" {
  let r : @store_native.RecordDraft = {
    message_id: Bytes::makei(16, i => i.to_byte()),
    visible_time: 1UL,
    append_time: 1UL,
    producer_seq: 1UL,
    key: b"k",
    headers: b"",
    value: b"v",
  }
  let meta : @store_native.BatchMeta = {
    base_offset: 0UL,
    producer_epoch: 1U,
    first_timestamp: 1UL,
    max_timestamp: 1UL,
    producer_id: 1UL,
    first_sequence: 1UL,
    leader_epoch: 1UL,
  }
  let bytes = @store_native.encode_batch(meta, [r])
  let bad : Array[Byte] = []
  let mut i = 0
  while i < bytes.length() {
    bad.push(bytes[i])
    i = i + 1
  }
  bad[116] = 0
  match @store_native.decode_batch(Bytes::from_array(bad)[:]) {
    @store_native.BatchInvalid(@store_native.BadCrc) => ()
    _ => fail("expected BadCrc")
  }
}
///|
test "decode_batches reads two appended batches" {
  let r1 : @store_native.RecordDraft = {
    message_id: Bytes::makei(16, i => i.to_byte()),
    visible_time: 10UL,
    append_time: 10UL,
    producer_seq: 1UL,
    key: b"a",
    headers: b"",
    value: b"1",
  }
  let r2 : @store_native.RecordDraft = {
    message_id: Bytes::makei(16, i => if i == 15 { b'\x01' } else { i.to_byte() }),
    visible_time: 20UL,
    append_time: 20UL,
    producer_seq: 2UL,
    key: b"b",
    headers: b"",
    value: b"2",
  }
  let m1 : @store_native.BatchMeta = {
    base_offset: 0UL, producer_epoch: 1U, first_timestamp: 10UL, max_timestamp: 10UL,
    producer_id: 7UL, first_sequence: 1UL, leader_epoch: 1UL,
  }
  let m2 : @store_native.BatchMeta = {
    base_offset: 1UL, producer_epoch: 1U, first_timestamp: 20UL, max_timestamp: 20UL,
    producer_id: 7UL, first_sequence: 2UL, leader_epoch: 1UL,
  }
  let both : Array[Byte] = []
  for b in @store_native.encode_batch(m1, [r1]) { both.push(b) }
  for b in @store_native.encode_batch(m2, [r2]) { both.push(b) }
  match @store_native.decode_batches(Bytes::from_array(both)[:]) {
    @store_native.Batches(bs) => {
      assert_eq(bs.length(), 2)
      assert_eq(bs[0].meta.base_offset, 0UL)
      assert_eq(bs[1].meta.base_offset, 1UL)
      assert_eq(bs[1].records[0].producer_seq, 2UL)
    }
    _ => fail("expected Batches")
  }
  let wrong : @store_native.BatchMeta = {
    base_offset: 5UL, producer_epoch: 1U, first_timestamp: 20UL, max_timestamp: 20UL,
    producer_id: 7UL, first_sequence: 2UL, leader_epoch: 1UL,
  }
  let bad = @store_native.encode_batch(wrong, [r2])
  match @store_native.decode_batches(bad[:]) {
    @store_native.BatchesInvalid(@store_native.BadOffset) => ()
    _ => fail("expected BadOffset")
  }
}