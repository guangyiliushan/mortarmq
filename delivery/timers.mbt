/// Timer heap candidate. The heap is only a wake-up signal: the caller must
/// re-check the Store state and the generation before visible effect.
/// docs: D06/ADR-517, ADR-518, AC-517, AC-518

///|
pub(all) struct TimerEntry {
  due_ms : UInt64
  task_id : UInt64
  generation : UInt64
}

///|
fn timer_before(a : TimerEntry, b : TimerEntry) -> Bool {
  if a.due_ms != b.due_ms { return a.due_ms < b.due_ms }
  if a.task_id != b.task_id { return a.task_id < b.task_id }
  a.generation < b.generation
}

///|
pub struct TimerHeap {
  priv mut heap : Array[TimerEntry]
}

///|
pub fn TimerHeap::new() -> TimerHeap { { heap: [] } }

///|
pub fn TimerHeap::pending_count(self : TimerHeap) -> Int32 { self.heap.length() }

///|
fn timer_sift_up(heap : Array[TimerEntry], index : Int32) -> Unit {
  let mut cur = index
  while cur > 0 {
    let parent = (cur - 1) / 2
    if timer_before(heap[cur], heap[parent]) {
      let tmp = heap[cur]
      heap[cur] = heap[parent]
      heap[parent] = tmp
      cur = parent
    } else { break }
  }
}

///|
fn timer_sift_down(heap : Array[TimerEntry], index : Int32) -> Unit {
  let mut cur = index
  let mut done = false
  while !done {
    let left = cur * 2 + 1
    let right = cur * 2 + 2
    let mut best = cur
    if left < heap.length() && timer_before(heap[left], heap[best]) { best = left }
    if right < heap.length() && timer_before(heap[right], heap[best]) { best = right }
    if best == cur { done = true } else {
      let tmp = heap[cur]; heap[cur] = heap[best]; heap[best] = tmp
      cur = best
    }
  }
}

///|
pub fn TimerHeap::schedule(self : TimerHeap, due_ms : UInt64, task_id : UInt64, generation : UInt64) -> Unit {
  self.heap.push({ due_ms, task_id, generation })
  timer_sift_up(self.heap, self.heap.length() - 1)
}

///|
pub fn TimerHeap::cancel(self : TimerHeap, task_id : UInt64, generation : UInt64) -> Bool {
  let kept : Array[TimerEntry] = []
  let mut removed = false
  for e in self.heap {
    if e.task_id == task_id && e.generation == generation { removed = true } else { kept.push(e) }
  }
  if removed { self.heap = kept; let mut i = kept.length() / 2; while i >= 0 { timer_sift_down(self.heap, i); if i == 0 { break }; i = i - 1 } }
  removed
}

///|
pub fn TimerHeap::next_due_ms(self : TimerHeap) -> UInt64? {
  if self.heap.length() == 0 { None } else { Some(self.heap[0].due_ms) }
}

///|
pub fn TimerHeap::due(self : TimerHeap, now_ms : UInt64) -> Array[TimerEntry] {
  let out : Array[TimerEntry] = []
  while self.heap.length() > 0 && self.heap[0].due_ms <= now_ms {
    let head = self.heap[0]
    let last = self.heap.length() - 1
    self.heap[0] = self.heap[last]
    let _ = self.heap.pop()
    if self.heap.length() > 0 { timer_sift_down(self.heap, 0) }
    out.push(head)
  }
  out
}

///|
pub fn TimerHeap::rebuild(entries : Array[TimerEntry]) -> TimerHeap {
  let h = TimerHeap::new()
  for e in entries { h.schedule(e.due_ms, e.task_id, e.generation) }
  h
}

///|
pub fn entry_is_current(e : TimerEntry, current_generation : UInt64) -> Bool {
  e.generation == current_generation
}
