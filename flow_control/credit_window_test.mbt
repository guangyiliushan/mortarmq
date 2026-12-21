///|
test "dual window: exhausting either dimension stops reserve" {
  let w = @flow_control.CreditWindow::new(2U, 10240U)
  assert_eq(w.reserve(1U, 6144U), true)
  assert_eq(w.reserve(1U, 4096U), true)
  assert_eq(w.free_count(), 0U)
  assert_eq(w.free_bytes(), 0U)
  assert_eq(w.reserve(1U, 1024U), false)
}

///|
test "ACK only makes returnable; only a legal CREDIT restores free" {
  let w = @flow_control.CreditWindow::new(2U, 10240U)
  assert_eq(w.reserve(1U, 6144U), true)
  assert_eq(w.reserve(1U, 4096U), true)
  assert_eq(w.settle(1U, 4096U), true)
  assert_eq(w.free_bytes(), 0U)
  assert_eq(w.returnable_bytes(), 4096U)
  assert_eq(w.credit_add(1U, 4096U), true)
  assert_eq(w.free_bytes(), 4096U)
  assert_eq(w.reserve(1U, 3000U), true)
  assert_eq(w.reserve(1U, 5000U), false)
}

///|
test "repeated return has zero net gain; over-return is rejected" {
  let w = @flow_control.CreditWindow::new(4U, 4096U)
  assert_eq(w.reserve(2U, 2048U), true)
  assert_eq(w.credit_set(1U, 1024U), false)
  assert_eq(w.settle(2U, 2048U), true)
  assert_eq(w.credit_add(2U, 2048U), true)
  assert_eq(w.free_count(), 4U)
  assert_eq(w.credit_add(2U, 2048U), false)
  assert_eq(w.free_count(), 4U)
}

///|
test "closing partition 0 leaves partition 1's 4 count / 400 bytes outstanding" {
  let w = @flow_control.CreditWindow::new(8U, 800U)
  assert_eq(w.reserve(4U, 400U), true)
  assert_eq(w.reserve(4U, 400U), true)
  assert_eq(w.release_partition(4U, 400U), true)
  assert_eq(w.outstanding_count(), 4U)
  assert_eq(w.outstanding_bytes(), 400U)
  assert_eq(w.free_count(), 4U)
  assert_eq(w.free_bytes(), 400U)
}
