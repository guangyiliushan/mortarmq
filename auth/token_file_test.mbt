///|
test "token file accepts the matching digest and scope" {
  let line = b"1a7674eb4ee78df7e1ac439a93c3fa8e3c945784d4dec9fd8e3011738b2f1d62\ta\ta\tn\treader\n"
  assert_eq(@auth.is_authorized(line[:], b"tok"[:], b"a"[:], b"n"[:]), true)
  assert_eq(@auth.is_authorized(line[:], b"bad"[:], b"a"[:], b"n"[:]), false)
  assert_eq(@auth.is_authorized(line[:], b"tok"[:], b"b"[:], b"n"[:]), false)
  assert_eq(@auth.is_authorized(line[:], b"tok"[:], b"a"[:], b"x"[:]), false)
}
///|
test "token file rejects duplicate digest, unknown role and empty field" {
  let good = b"1a7674eb4ee78df7e1ac439a93c3fa8e3c945784d4dec9fd8e3011738b2f1d62\ta\ta\tn\treader\n"
  assert_eq(@auth.valid_token_file(good[:]), true)
  let dup = b"1a7674eb4ee78df7e1ac439a93c3fa8e3c945784d4dec9fd8e3011738b2f1d62\ta\ta\tn\treader\n1a7674eb4ee78df7e1ac439a93c3fa8e3c945784d4dec9fd8e3011738b2f1d62\tb\tb\tn\treader\n"
  assert_eq(@auth.valid_token_file(dup[:]), false)
  assert_eq(@auth.valid_token_file(b"1a7674eb4ee78df7e1ac439a93c3fa8e3c945784d4dec9fd8e3011738b2f1d62\ta\ta\tn\tbogus\n"[:]), false)
  assert_eq(@auth.valid_token_file(b"1a7674eb4ee78df7e1ac439a93c3fa8e3c945784d4dec9fd8e3011738b2f1d62\ta\ta\t\treader\n"[:]), false)
}
///|
test "role_code returns reader and writer codes" {
  let reader = b"1a7674eb4ee78df7e1ac439a93c3fa8e3c945784d4dec9fd8e3011738b2f1d62\ta\ta\tn\treader\n"
  assert_eq(@auth.role_code(reader[:], b"tok"[:], b"a"[:], b"n"[:]), 1U)
  let writer = b"1a7674eb4ee78df7e1ac439a93c3fa8e3c945784d4dec9fd8e3011738b2f1d62\ta\ta\tn\twriter\n"
  assert_eq(@auth.role_code(writer[:], b"tok"[:], b"a"[:], b"n"[:]), 2U)
  assert_eq(@auth.role_code(reader[:], b"bad"[:], b"a"[:], b"n"[:]), 0U)
}