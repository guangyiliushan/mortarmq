///|
test "ledger snapshot round trip restores floors and claims" {
  let l = @group.AckLedger::new(1UL)
  ignore(l.claim(1UL)); ignore(l.ack(1UL)); ignore(l.claim(2UL))
  let b = @group.encode_ledger_snapshot(l)
  match @group.decode_ledger_snapshot(b[:], 1UL) {
    @group.LedgerSnapshot(x) => {
      assert_eq(x.ack_floor(), 1UL)
      assert_eq(x.settled_floor(), 1UL)
      assert_eq(x.next_seq(), 2UL)
      assert_eq(x.version(), 3UL)
      assert_eq(x.claim(2UL), false)
    }
    _ => fail("expected LedgerSnapshot")
  }
}