/// ACK (05) field decoder: subscription:U16, P, G, mode:U8,
/// items:A(D), flags:U16. docs: D04/ADR-416.

///|
pub(all) struct AckItem {
  seq : UInt64
  delivery_id : UInt64
}

///|
pub(all) struct AckRequest {
  subscription : UInt
  topic : UInt64
  incarnation : BytesView
  partition : UInt
  group_instance : BytesView
  member_id : UInt64
  membership : UInt64
  assignment : UInt64
  ownership : UInt64
  mode : UInt
  item_count : UInt
  flags : UInt
  items : Array[AckItem]
}

///|
pub enum AckError {
  Body
  Meta
  FieldShape
  FieldValue
}

///|
pub enum AckResult {
  Ack(AckRequest)
  AckInvalid(AckError)
}

///|
fn ack_be_u64(d : BytesView) -> UInt64 {
  let mut v = 0UL
  let mut i = 0
  while i < 8 { v = v * 256UL + d[i].to_uint().to_uint64(); i = i + 1 }
  v
}
///|
pub fn parse_ack(body : BytesView) -> AckResult {
  let (meta, value) = match parse_body(body) {
    Body(m, v) => (m, v)
    BodyInvalid(_) => return AckInvalid(Body)
  }
  ignore(value)
  let fs = match parse_meta(meta) {
    Meta(f) => f
    MetaInvalid(_) => return AckInvalid(Meta)
  }
  if fs.length() != 6 { return AckInvalid(FieldShape) }
  if fs[0].tag != 1U || fs[1].tag != 3U || fs[2].tag != 5U || fs[3].tag != 7U || fs[4].tag != 9U || fs[5].tag != 11U { return AckInvalid(FieldShape) }
  if fs[0].data.length() != 2 || fs[1].data.length() != 26 || fs[2].data.length() != 48 || fs[3].data.length() != 1 || fs[5].data.length() != 2 { return AckInvalid(FieldShape) }
  let mode = fs[3].data[0].to_uint()
  if mode > 2U { return AckInvalid(FieldValue) }
  let flags = be_u16(fs[5].data)
  if flags > 1U { return AckInvalid(FieldValue) }
  if flags == 1U && mode != 0U { return AckInvalid(FieldValue) }
  let items = fs[4].data
  if items.length() < 2 { return AckInvalid(FieldShape) }
  let count = be_u16(items)
  if count < 1U || count > 256U { return AckInvalid(FieldValue) }
  if 2 + count.reinterpret_as_int() * 16 != items.length() { return AckInvalid(FieldValue) }
  let items_out : Array[AckItem] = []
  let mut q = 2
  let mut ii = 0
  while ii < count.reinterpret_as_int() {
    items_out.push({ seq: ack_be_u64(items[q:q + 8]), delivery_id: ack_be_u64(items[q + 8:q + 16]) })
    q = q + 16
    ii = ii + 1
  }
  let p = fs[1].data
  let g = fs[2].data
  Ack({
    subscription: be_u16(fs[0].data),
    topic: ack_be_u64(p[0:8]),
    incarnation: p[8:24],
    partition: be_u16(p[24:26]),
    group_instance: g[0:16],
    member_id: ack_be_u64(g[16:24]),
    membership: ack_be_u64(g[24:32]),
    assignment: ack_be_u64(g[32:40]),
    ownership: ack_be_u64(g[40:48]),
    mode,
    item_count: count,
    flags,
    items: items_out,
  })
}
