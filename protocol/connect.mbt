/// CONNECT (01) field decoder from the meta TLV table.
/// Fields in order with tags 1,3,5,...,19: version:U8, requested:U64,
/// required:U64, token:B, tenant:S, ns:S, N:U16, C:U16, bytes:U32,
/// control_bytes:U32. docs: D04/ADR-416.

///|
pub(all) struct ConnectRequest {
  version : UInt
  requested : UInt
  required : UInt
  token : BytesView
  tenant : BytesView
  ns : BytesView
  n : UInt
  c : UInt
  bytes : UInt
  control_bytes : UInt
}

///|
pub enum ConnectError {
  Body
  Meta
  FieldShape
  FieldValue
}

///|
pub enum ConnectResult {
  Connect(ConnectRequest)
  ConnectInvalid(ConnectError)
}

///|
fn be_u16(d : BytesView) -> UInt {
  (d[0].to_uint() << 8) + d[1].to_uint()
}

///|
fn be_u32(d : BytesView) -> UInt {
  (d[0].to_uint() << 24) + (d[1].to_uint() << 16) + (d[2].to_uint() << 8) + d[3].to_uint()
}

///|
fn be_u64(d : BytesView) -> UInt {
  let mut v = 0U
  let mut i = 0
  while i < 8 { v = (v << 8) + d[i].to_uint(); i = i + 1 }
  v
}

///|
pub fn parse_connect(body : BytesView) -> ConnectResult {
  let (meta, value) = match parse_body(body) {
    Body(m, v) => (m, v)
    BodyInvalid(_) => return ConnectInvalid(Body)
  }
  if value.length() != 0 { return ConnectInvalid(FieldShape) }
  let fs = match parse_meta(meta) {
    Meta(f) => f
    MetaInvalid(_) => return ConnectInvalid(Meta)
  }
  if fs.length() != 10 { return ConnectInvalid(FieldShape) }
  let mut i = 0
  while i < 10 {
    if fs[i].tag != (i * 2 + 1).reinterpret_as_uint() { return ConnectInvalid(FieldShape) }
    i = i + 1
  }
  if fs[0].data.length() != 1 { return ConnectInvalid(FieldShape) }
  if fs[1].data.length() != 8 || fs[2].data.length() != 8 { return ConnectInvalid(FieldShape) }
  if fs[6].data.length() != 2 || fs[7].data.length() != 2 { return ConnectInvalid(FieldShape) }
  if fs[8].data.length() != 4 || fs[9].data.length() != 4 { return ConnectInvalid(FieldShape) }
  let token = fs[3].data
  let token_len = be_u32(token).reinterpret_as_int()
  if token_len + 4 != token.length() { return ConnectInvalid(FieldValue) }
  let tenant = fs[4].data
  let tenant_len = be_u16(tenant).reinterpret_as_int()
  if tenant_len + 2 != tenant.length() { return ConnectInvalid(FieldValue) }
  let ns = fs[5].data
  let ns_len = be_u16(ns).reinterpret_as_int()
  if ns_len + 2 != ns.length() { return ConnectInvalid(FieldValue) }
  let req = ConnectRequest::{
    version: fs[0].data[0].to_uint(),
    requested: be_u64(fs[1].data),
    required: be_u64(fs[2].data),
    token: token[4:],
    tenant: tenant[2:],
    ns: ns[2:],
    n: be_u16(fs[6].data),
    c: be_u16(fs[7].data),
    bytes: be_u32(fs[8].data),
    control_bytes: be_u32(fs[9].data),
  }
  Connect(req)
}
