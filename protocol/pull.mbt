/// PULL (0B) field decoder: subscription:U16, G, max_count:U32,
/// max_bytes:U32, wait_ms:U32 (0..5000). docs: D04/ADR-416.

///|
pub(all) struct PullRequest {
  subscription : UInt
  group_instance : BytesView
  member_id : UInt
  membership : UInt
  assignment : UInt
  ownership : UInt
  max_count : UInt
  max_bytes : UInt
  wait_ms : UInt
}

///|
pub enum PullError {
  Body
  Meta
  FieldShape
  FieldValue
}

///|
pub enum PullResult {
  Pull(PullRequest)
  PullInvalid(PullError)
}

///|
pub fn parse_pull(body : BytesView) -> PullResult {
  let (meta, value) = match parse_body(body) {
    Body(m, v) => (m, v)
    BodyInvalid(_) => return PullInvalid(Body)
  }
  ignore(value)
  let fs = match parse_meta(meta) {
    Meta(f) => f
    MetaInvalid(_) => return PullInvalid(Meta)
  }
  if fs.length() != 5 { return PullInvalid(FieldShape) }
  if fs[0].tag != 1U || fs[1].tag != 3U || fs[2].tag != 5U || fs[3].tag != 7U || fs[4].tag != 9U { return PullInvalid(FieldShape) }
  if fs[0].data.length() != 2 || fs[1].data.length() != 48 || fs[2].data.length() != 4 || fs[3].data.length() != 4 || fs[4].data.length() != 4 { return PullInvalid(FieldShape) }
  let wait = be_u32(fs[4].data)
  if wait > 5000U { return PullInvalid(FieldValue) }
  let g = fs[1].data
  Pull({
    subscription: be_u16(fs[0].data),
    group_instance: g[0:16],
    member_id: be_u64(g[16:24]),
    membership: be_u64(g[24:32]),
    assignment: be_u64(g[32:40]),
    ownership: be_u64(g[40:48]),
    max_count: be_u32(fs[2].data),
    max_bytes: be_u32(fs[3].data),
    wait_ms: wait,
  })
}
