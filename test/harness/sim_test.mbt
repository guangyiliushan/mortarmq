///|
test "same seed twice gives an identical trace" {
  let a = @harness.run(7UL, 5UL, false)
  let b = @harness.run(7UL, 5UL, false)
  assert_eq(a.order, b.order)
  assert_eq(a.hit, b.hit)
  assert_eq(a.digest_before, b.digest_before)
}

///|
test "swapping two same-due events changes the trace" {
  let a = @harness.run(7UL, 8UL, false)
  let b = @harness.run(7UL, 8UL, true)
  assert_eq(a.order == b.order, false)
}

///|
test "a kill-at outside the schedule is rejected (not hit)" {
  let t = @harness.run(7UL, 99UL, false)
  assert_eq(t.hit, 999UL)
  assert_eq(@harness.run(7UL, 3UL, false).hit, 3UL)
}

///|
test "different seeds differ; a shorter fault leaves a shorter trace" {
  assert_eq(@harness.run(7UL, 8UL, false).order == @harness.run(8UL, 8UL, false).order, false)
  assert_eq(@harness.run(7UL, 3UL, false).order.length(), 3)
  assert_eq(@harness.run(7UL, 8UL, false).order.length(), 8)
}
