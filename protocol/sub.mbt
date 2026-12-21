/// SUB (04) field decoder: topic:U64, incarnation:I, partition:U16 (FFFF),
/// group:S, member:U64, mode:U8, life:U8, start:U8, credit_count:U32,
/// credit_bytes:U32. docs: D04/ADR-416.

///|
pub(all) struct SubRequest {
  topic : UInt
  incarnation : BytesView
  partition : UInt
  group : BytesView
  member_id : UInt
  mode : UInt
  life : UInt
  start : UInt
  credit_count : UInt
  credit_bytes : UInt
}

///|
pub enum SubError {
  Body
  Meta
  FieldShape
  FieldValue
}

///|
pub enum SubResult {
  Sub(SubRequest)
  SubInvalid(SubError)
}

///|
pub fn parse_sub(body : BytesView) -> SubResult {
  let (meta, value) = match parse_body(body) {
    Body(m, v) => (m, v)
    BodyInvalid(_) => return SubInvalid(Body)
  }
  ignore(value)
  let fs = match parse_meta(meta) {
    Meta(f) => f
    MetaInvalid(_) => return SubInvalid(Meta)
  }
  if fs.length() != 10 { return SubInvalid(FieldShape) }
  let mut i = 0
  while i < 10 {
    if fs[i].tag != (i * 2 + 1).reinterpret_as_uint() { return SubInvalid(FieldShape) }
    i = i + 1
  }
  if fs[0].data.length() != 8 || fs[1].data.length() != 16 || fs[2].data.length() != 2 || fs[4].data.length() != 8 || fs[5].data.length() != 1 || fs[6].data.length() != 1 || fs[7].data.length() != 1 || fs[8].data.length() != 4 || fs[9].data.length() != 4 { return SubInvalid(FieldShape) }
  let partition = be_u16(fs[2].data)
  if partition != 65535U { return SubInvalid(FieldValue) }
  let mode = fs[5].data[0].to_uint()
  let life = fs[6].data[0].to_uint()
  let start = fs[7].data[0].to_uint()
  if mode > 1U || life > 1U || start > 1U { return SubInvalid(FieldValue) }
  let g = fs[3].data
  if g.length() < 2 { return SubInvalid(FieldShape) }
  let glen = be_u16(g).reinterpret_as_int()
  if glen + 2 != g.length() { return SubInvalid(FieldValue) }
  Sub({
    topic: be_u64(fs[0].data),
    incarnation: fs[1].data,
    partition,
    group: g[2:],
    member_id: be_u64(fs[4].data),
    mode, life, start,
    credit_count: be_u32(fs[8].data),
    credit_bytes: be_u32(fs[9].data),
  })
}
