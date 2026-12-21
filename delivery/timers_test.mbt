///|
fn ids(es : Array[@delivery.TimerEntry]) -> Array[UInt64] {
  let out : Array[UInt64] = []
  for e in es { out.push(e.task_id) }
  out
}

///|
test "due boundary is inclusive; before is not, empty produces nothing" {
  let h = @delivery.TimerHeap::new()
  assert_eq(h.due(0UL).length(), 0)
  h.schedule(100UL, 1UL, 0UL)
  h.schedule(200UL, 2UL, 0UL)
  assert_eq(h.due(99UL).length(), 0)
  assert_eq(ids(h.due(100UL)), [1UL])
  assert_eq(h.pending_count(), 1)
  assert_eq(ids(h.due(200UL)), [2UL])
  assert_eq(h.pending_count(), 0)
}

///|
test "same tick order is deterministic and cancel is idempotent" {
  let h = @delivery.TimerHeap::new()
  h.schedule(100UL, 2UL, 0UL)
  h.schedule(100UL, 1UL, 0UL)
  assert_eq(ids(h.due(100UL)), [1UL, 2UL])
  h.schedule(100UL, 3UL, 0UL)
  assert_eq(h.cancel(3UL, 0UL), true)
  assert_eq(h.cancel(3UL, 0UL), false)
  assert_eq(h.pending_count(), 0)
  h.schedule(100UL, 3UL, 1UL)
  assert_eq(h.pending_count(), 1)
}

///|
test "rebuild from the persistent due index yields the same ordered set" {
  let entries : Array[@delivery.TimerEntry] = [
    { due_ms: 300UL, task_id: 7UL, generation: 0UL },
    { due_ms: 100UL, task_id: 3UL, generation: 0UL },
    { due_ms: 200UL, task_id: 5UL, generation: 0UL },
  ]
  let h = @delivery.TimerHeap::rebuild(entries)
  assert_eq(ids(h.due(300UL)), [3UL, 5UL, 7UL])
}

///|
test "a stale generation is not a valid wake; the current one is" {
  let old : @delivery.TimerEntry = { due_ms: 100UL, task_id: 9UL, generation: 1UL }
  let cur : @delivery.TimerEntry = { due_ms: 100UL, task_id: 9UL, generation: 2UL }
  assert_eq(@delivery.entry_is_current(old, 2UL), false)
  assert_eq(@delivery.entry_is_current(cur, 2UL), true)
  let h = @delivery.TimerHeap::new()
  h.schedule(100UL, 9UL, 1UL)
  h.schedule(100UL, 9UL, 2UL)
  let due = h.due(100UL)
  assert_eq(due.length(), 2)
  let mut current = 0
  for e in due { if @delivery.entry_is_current(e, 2UL) { current = current + 1 } }
  assert_eq(current, 1)
}
