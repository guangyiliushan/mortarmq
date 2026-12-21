/// DECLARE (02) top-level decoder and action 1 TOPIC_CREATE args.
/// fields by tag: action:U8, mutation:I(16), expected_revision:U64, args:B.
/// docs: D04/ADR-416.

///|
pub(all) struct DeclareRequest {
  action : UInt
  mutation : BytesView
  expected_revision : UInt
  args : BytesView
  topic_name : BytesView
  partitions : UInt
  durability : UInt
}

///|
pub enum DeclareError {
  Body
  Meta
  FieldShape
  FieldValue
}

///|
pub enum DeclareResult {
  Declare(DeclareRequest)
  DeclareInvalid(DeclareError)
}

///|
pub fn parse_declare(body : BytesView) -> DeclareResult {
  let (meta, value) = match parse_body(body) {
    Body(m, v) => (m, v)
    BodyInvalid(_) => return DeclareInvalid(Body)
  }
  ignore(value)
  let fs = match parse_meta(meta) {
    Meta(f) => f
    MetaInvalid(_) => return DeclareInvalid(Meta)
  }
  if fs.length() != 4 { return DeclareInvalid(FieldShape) }
  if fs[0].tag != 1U || fs[1].tag != 3U || fs[2].tag != 5U || fs[3].tag != 7U { return DeclareInvalid(FieldShape) }
  if fs[0].data.length() != 1 || fs[1].data.length() != 16 || fs[2].data.length() != 8 { return DeclareInvalid(FieldShape) }
  let args = fs[3].data
  if args.length() < 4 { return DeclareInvalid(FieldShape) }
  let args_len = be_u32(args).reinterpret_as_int()
  if args_len + 4 != args.length() { return DeclareInvalid(FieldValue) }
  let action = fs[0].data[0].to_uint()
  let mut topic_name : BytesView = b""[:]
  let mut partitions = 0U
  let mut durability = 0U
  if action == 1U {
    let a = args[4:]
    if a.length() < 2 { return DeclareInvalid(FieldValue) }
    let nlen = be_u16(a).reinterpret_as_int()
    if 2 + nlen + 3 != a.length() { return DeclareInvalid(FieldValue) }
    topic_name = a[2:2 + nlen]
    partitions = be_u16(a[2 + nlen:4 + nlen])
    durability = a[4 + nlen].to_uint()
    if partitions == 0U || durability > 2U { return DeclareInvalid(FieldValue) }
  }
  Declare({
    action,
    mutation: fs[1].data,
    expected_revision: be_u64(fs[2].data),
    args,
    topic_name,
    partitions,
    durability,
  })
}
