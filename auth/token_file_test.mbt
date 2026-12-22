///|
test "token file accepts the matching digest and scope" {
  let line = b"1a7674eb4ee78df7e1ac439a93c3fa8e3c945784d4dec9fd8e3011738b2f1d62\ta\ta\tn\treader\n"
  assert_eq(@auth.is_authorized(line[:], b"tok"[:], b"a"[:], b"n"[:]), true)
  assert_eq(@auth.is_authorized(line[:], b"bad"[:], b"a"[:], b"n"[:]), false)
  assert_eq(@auth.is_authorized(line[:], b"tok"[:], b"b"[:], b"n"[:]), false)
  assert_eq(@auth.is_authorized(line[:], b"tok"[:], b"a"[:], b"x"[:]), false)
}