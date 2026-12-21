/// Deterministic simulation harness candidate: one seed gives one trace.
/// docs: D10/§? (deterministic simulation); the reset top-five card expectation.

///|
pub(all) struct SimEvent {
  due : UInt64
  seq : UInt64
  kind : Byte
}

///|
pub(all) struct SimTrace {
  order : Array[UInt64]
  hit : UInt64
  digest_before : UInt64
  digest_after : UInt64
}

///|
fn mix64(x : UInt64) -> UInt64 {
  let mut z = x + 0x9E3779B97F4A7C15UL
  z = (z ^ (z >> 30)) * 0xBF58476D1CE4E5B9UL
  z = (z ^ (z >> 27)) * 0x94D049BB133111EBUL
  z ^ (z >> 31)
}

///|
pub fn schedule(seed : UInt64) -> Array[SimEvent] {
  let out : Array[SimEvent] = []
  for i in 0..<8 {
    let r = mix64(seed + i.to_uint64() * 17UL)
    out.push({ due: i.to_uint64() / 2UL + (r % 2UL), seq: i.to_uint64(), kind: (r % 3UL).to_byte() })
  }
  out
}

///|
fn event_before(a : SimEvent, b : SimEvent) -> Bool {
  if a.due != b.due { a.due < b.due } else { a.seq < b.seq }
}

///|
fn insertion_sort(a : Array[SimEvent]) -> Unit {
  let mut i = 1
  while i < a.length() {
    let x = a[i]
    let mut j = i - 1
    while j >= 0 && event_before(x, a[j]) {
      a[j + 1] = a[j]
      j = j - 1
    }
    a[j + 1] = x
    i = i + 1
  }
}

///|
pub fn run(seed : UInt64, fault_at : UInt64, swap_tie : Bool) -> SimTrace {
  let events = schedule(seed)
  insertion_sort(events)
  if swap_tie {
    let mut k = 1
    while k < events.length() {
      if events[k].due == events[k - 1].due {
        let tmp = events[k]
        events[k] = events[k - 1]
        events[k - 1] = tmp
        break
      }
      k = k + 1
    }
  }
  let order : Array[UInt64] = []
  let mut digest_before = 0UL
  let mut i = 0UL
  while i < 8UL {
    if i == fault_at { break }
    let e = events[i.to_int()]
    digest_before = (digest_before * 31UL + e.seq) % 65521UL
    order.push(e.seq)
    i = i + 1UL
  }
  let hit = if fault_at < 8UL { i } else { 999UL }
  { order, hit, digest_before, digest_after: digest_before }
}
