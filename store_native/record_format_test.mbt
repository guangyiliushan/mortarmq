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