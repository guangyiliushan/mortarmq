/// Sliding prefix bitmap ported from the frozen reference algorithm.
/// Tracks a bounded window of out-of-order sequence numbers and exposes only
/// the contiguous prefix, never the maximum seen number.
///
/// docs: D07/AC-607, AC-504; D06/AC-516

///|
/// Window width for the normal group traversal bound (256 positions).
pub const SLIDING_WINDOW_BITS : Int32 = 256

///|
/// One bounded sliding window of sequence numbers.
pub struct SlidingBitmap {
  priv words : Array[UInt64]
  priv mut floor : UInt64
}

///|
/// Start with the next sequence to consume; sequences below it are consumed.
pub fn SlidingBitmap::new(floor : UInt64) -> SlidingBitmap {
  { words: Array::make(4, 0UL), floor }
}

///|
/// Mark one sequence. Returns true only if it was inside the window and new.
pub fn SlidingBitmap::mark(self : SlidingBitmap, seq : UInt64) -> Bool {
  if seq < self.floor {
    return false
  }
  if seq - self.floor >= SLIDING_WINDOW_BITS.to_uint64() {
    return false
  }
  let residue = (seq & 255UL).to_int()
  let mask = 1UL << (residue % 64)
  let word = residue / 64
  if (self.words[word] & mask) != 0UL {
    return false
  }
  self.words[word] = self.words[word] | mask
  self.consume_prefix()
  true
}

///|
fn SlidingBitmap::consume_prefix(self : SlidingBitmap) -> Unit {
  let head = (self.floor & 255UL).to_int()
  let head_mask = 1UL << (head % 64)
  let head_word = head / 64
  if (self.words[head_word] & head_mask) == 0UL {
    return
  }
  self.words[head_word] = self.words[head_word] ^ head_mask
  self.floor = self.floor + 1UL
  self.consume_prefix()
}

///|
/// True for a consumed or marked sequence; false past the window edge.
pub fn SlidingBitmap::is_marked(self : SlidingBitmap, seq : UInt64) -> Bool {
  if seq < self.floor {
    return true
  }
  if seq - self.floor >= SLIDING_WINDOW_BITS.to_uint64() {
    return false
  }
  let residue = (seq & 255UL).to_int()
  (self.words[residue / 64] & (1UL << (residue % 64))) != 0UL
}

///|
/// The contiguous prefix: the next sequence to consume.
pub fn SlidingBitmap::watermark(self : SlidingBitmap) -> UInt64 {
  self.floor
}
