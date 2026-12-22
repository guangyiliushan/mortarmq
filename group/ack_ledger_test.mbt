///|
test "ack ledger keeps the contiguous prefix, not the max seen" {
  let l = @group.AckLedger::new(41UL)
  assert_eq(l.ack_floor(), 40UL)
  assert_eq(l.settled_floor(), 40UL)
  assert_eq(l.next_seq(), 41UL)
  assert_eq(l.claim(43UL), true)
  assert_eq(l.claim(41UL), true)
  assert_eq(l.ack(43UL), true)
  assert_eq(l.ack_floor(), 40UL)
  assert_eq(l.ack(41UL), true)
  assert_eq(l.ack_floor(), 41UL)
  assert_eq(l.settled_floor(), 41UL)
  assert_eq(l.next_seq(), 42UL)
  assert_eq(l.ack(42UL), false)
  assert_eq(l.claim(42UL), true)
  assert_eq(l.ack(42UL), true)
  assert_eq(l.ack_floor(), 43UL)
  assert_eq(l.settled_floor(), 43UL)
  assert_eq(l.next_seq(), 44UL)
}

///|
test "ack ledger rejects duplicate claim and ack without claim" {
  let l = @group.AckLedger::new(1UL)
  assert_eq(l.ack(1UL), false)
  assert_eq(l.claim(1UL), true)
  assert_eq(l.claim(1UL), false)
  assert_eq(l.ack(1UL), true)
  assert_eq(l.ack(1UL), false)
  assert_eq(l.ack_floor(), 1UL)
}
///|
test "ack ledger version advances on claim and ack" {
  let l = @group.AckLedger::new(1UL)
  assert_eq(l.version(), 0UL)
  assert_eq(l.claim(1UL), true)
  assert_eq(l.version(), 1UL)
  assert_eq(l.ack(1UL), true)
  assert_eq(l.version(), 2UL)
  assert_eq(l.claim(1UL), false)
  assert_eq(l.version(), 2UL)
}
///|
test "ack ledger is_claimed reports a persisted claim" {
  let l = @group.AckLedger::new(1UL)
  assert_eq(l.is_claimed(1UL), false)
  assert_eq(l.claim(1UL), true)
  assert_eq(l.is_claimed(1UL), true)
  assert_eq(l.ack(1UL), true)
  assert_eq(l.is_claimed(1UL), true)
}