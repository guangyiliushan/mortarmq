/// Static token file lookup: digest<TAB>tenant<TAB>principal<TAB>namespace<TAB>role.
/// docs: 09 ADR-812. This is the minimal ACL subset for the walking skeleton.

///|
fn tf_bytes_equal(a : BytesView, b : BytesView) -> Bool {
  if a.length() != b.length() { return false }
  let mut i = 0
  while i < a.length() {
    if a[i] != b[i] { return false }
    i = i + 1
  }
  true
}

///|
fn tf_hex_nibble(c : Byte) -> Int {
  if c >= b'0' && c <= b'9' { return (c.to_uint() - b'0'.to_uint()).reinterpret_as_int() }
  if c >= b'a' && c <= b'f' { return (c.to_uint() - b'a'.to_uint()).reinterpret_as_int() + 10 }
  0 - 1
}

///|
fn tf_hex_matches(field : BytesView, digest : Bytes) -> Bool {
  if field.length() != 64 || digest.length() != 32 { return false }
  let mut i = 0
  while i < 32 {
    let hi = tf_hex_nibble(field[i * 2])
    let lo = tf_hex_nibble(field[i * 2 + 1])
    if hi < 0 || lo < 0 { return false }
    if ((hi * 16 + lo).reinterpret_as_uint()).to_byte() != digest[i] { return false }
    i = i + 1
  }
  true
}

///|
pub fn is_authorized(data : BytesView, token : BytesView, tenant : BytesView, ns : BytesView) -> Bool {
  if !valid_token_file(data) { return false }
  let digest = @store_native.sha256(token)
  let mut i = 0
  while i < data.length() {
    let start = i
    while i < data.length() && data[i] != b'\n' { i = i + 1 }
    let mut e = i
    if e > start && data[e - 1] == b'\r' { e = e - 1 }
    let line = data[start:e]
    i = i + 1
    if line.length() == 0 { continue }
    let fields : Array[BytesView] = []
    let mut fs = 0
    let mut k = 0
    while k <= line.length() {
      if k == line.length() || line[k] == b'\t' {
        fields.push(line[fs:k])
        fs = k + 1
      }
      k = k + 1
    }
    if fields.length() == 5 &&
      tf_hex_matches(fields[0], digest) &&
      tf_bytes_equal(fields[1], tenant) &&
      tf_bytes_equal(fields[3], ns) &&
      (tf_bytes_equal(fields[4], b"reader") || tf_bytes_equal(fields[4], b"writer")) {
      return true
    }
  }
  false
}
///|
fn tf_fields(line : BytesView) -> Array[BytesView] {
  let fields : Array[BytesView] = []
  let mut fs = 0
  let mut k = 0
  while k <= line.length() {
    if k == line.length() || line[k] == b'\t' { fields.push(line[fs:k]); fs = k + 1 }
    k = k + 1
  }
  fields
}

///|
pub fn valid_token_file(data : BytesView) -> Bool {
  let digests : Array[BytesView] = []
  let mut i = 0
  while i < data.length() {
    let start = i
    while i < data.length() && data[i] != b'\n' { i = i + 1 }
    let mut e = i
    if e > start && data[e - 1] == b'\r' { e = e - 1 }
    let line = data[start:e]
    i = i + 1
    if line.length() == 0 { continue }
    let fields = tf_fields(line)
    if fields.length() != 5 { return false }
    if fields[0].length() != 64 || fields[1].length() == 0 || fields[2].length() == 0 || fields[3].length() == 0 { return false }
    if !(tf_bytes_equal(fields[4], b"reader") || tf_bytes_equal(fields[4], b"writer")) { return false }
    for d in digests { if tf_bytes_equal(d, fields[0]) { return false } }
    digests.push(fields[0])
  }
  true
}
///|
/// 0 none, 1 reader, 2 writer.
pub fn role_code(data : BytesView, token : BytesView, tenant : BytesView, ns : BytesView) -> UInt {
  if !valid_token_file(data) { return 0U }
  let digest = @store_native.sha256(token)
  let mut i = 0
  while i < data.length() {
    let start = i
    while i < data.length() && data[i] != b'\n' { i = i + 1 }
    let mut e = i
    if e > start && data[e - 1] == b'\r' { e = e - 1 }
    let line = data[start:e]
    i = i + 1
    if line.length() == 0 { continue }
    let fields = tf_fields(line)
    if fields.length() == 5 &&
      tf_hex_matches(fields[0], digest) &&
      tf_bytes_equal(fields[1], tenant) &&
      tf_bytes_equal(fields[3], ns) {
      if tf_bytes_equal(fields[4], b"writer") { return 2U }
      if tf_bytes_equal(fields[4], b"reader") { return 1U }
    }
  }
  0U
}