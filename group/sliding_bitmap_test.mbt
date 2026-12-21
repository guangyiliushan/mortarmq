/// Independent model: a plain set plus the contiguous-prefix scan.

///|
fn has(seen : Array[UInt64], x : UInt64) -> Bool {
  for v in seen {
    if v == x {
      return true
    }
  }
  false
}

///|
fn expected_next(seen : Array[UInt64], start : UInt64) -> UInt64 {
  let mut n = start
  while has(seen, n) {
    n = n + 1UL
  }
  n
}

///|
test "out-of-order marks never move past the first hole" {
  let b = @group.SlidingBitmap::new(41UL)
  assert_eq(@group.SlidingBitmap::mark(b, 43UL), true)
  assert_eq(@group.SlidingBitmap::watermark(b), 41UL)
  assert_eq(@group.SlidingBitmap::mark(b, 41UL), true)
  assert_eq(@group.SlidingBitmap::watermark(b), 42UL)
  assert_eq(@group.SlidingBitmap::mark(b, 43UL), false)
  assert_eq(@group.SlidingBitmap::mark(b, 42UL), true)
  assert_eq(@group.SlidingBitmap::watermark(b), 44UL)
}

///|
test "normal group boundary: the 256th position is accepted, the 257th is not" {
  let b = @group.SlidingBitmap::new(1UL)
  assert_eq(@group.SlidingBitmap::mark(b, 257UL), false)
  assert_eq(@group.SlidingBitmap::mark(b, 256UL), true)
  assert_eq(@group.SlidingBitmap::mark(b, 1UL), true)
  assert_eq(@group.SlidingBitmap::watermark(b), 2UL)
  assert_eq(@group.SlidingBitmap::is_marked(b, 256UL), true)
}

///|
test "independent set model matches after every mark" {
  let b = @group.SlidingBitmap::new(1UL)
  let seen : Array[UInt64] = []
  let steps : Array[UInt64] = [7, 3, 1, 2, 5, 4, 6, 9]
  for s in steps {
    ignore(@group.SlidingBitmap::mark(b, s))
    seen.push(s)
    assert_eq(@group.SlidingBitmap::watermark(b), expected_next(seen, 1UL))
  }
}
