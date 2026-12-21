/// PUB (03) field decoder: P, W, key:B (<=255), headers:H.
/// P=O(topic:U64,incarnation:I(16),partition:U16); W=O(producer:U64,
/// epoch:U16,sequence:U64). docs: D04/ADR-416.

///|
pub(all) struct PubRequest {
  topic : UInt
  incarnation : BytesView
  partition : UInt
  producer : UInt
  epoch : UInt
  sequence : UInt
  key : BytesView
  header_count : UInt
  headers_raw : BytesView
  value : BytesView
}

///|
pub enum PubError {
  Body
  Meta
  FieldShape
  FieldValue
}

///|
pub enum PubResult {
  Pub(PubRequest)
  PubInvalid(PubError)
}

///|
pub fn parse_pub(body : BytesView) -> PubResult {
  let (meta, value) = match parse_body(body) {
    Body(m, v) => (m, v)
    BodyInvalid(_) => return PubInvalid(Body)
  }
  let fs = match parse_meta(meta) {
    Meta(f) => f
    MetaInvalid(_) => return PubInvalid(Meta)
  }
  if fs.length() != 4 { return PubInvalid(FieldShape) }
  if fs[0].tag != 1U || fs[1].tag != 3U || fs[2].tag != 5U || fs[3].tag != 7U { return PubInvalid(FieldShape) }
  if fs[0].data.length() != 26 { return PubInvalid(FieldShape) }
  if fs[1].data.length() != 18 { return PubInvalid(FieldShape) }
  let key = fs[2].data
  let klen = be_u32(key).reinterpret_as_int()
  if klen > 255 || klen + 4 != key.length() { return PubInvalid(FieldValue) }
  let hs = fs[3].data
  if hs.length() < 1 { return PubInvalid(FieldShape) }
  let hcount = hs[0].to_uint()
  if hcount > 16U || hs.length() > 4096 { return PubInvalid(FieldValue) }
  let mut pos = 1
  let mut i = 0U
  while i < hcount {
    if pos + 2 > hs.length() { return PubInvalid(FieldValue) }
    let nlen = be_u16(hs[pos:]).reinterpret_as_int()
    pos = pos + 2
    if pos + nlen > hs.length() { return PubInvalid(FieldValue) }
    pos = pos + nlen
    if pos + 4 > hs.length() { return PubInvalid(FieldValue) }
    let vlen = be_u32(hs[pos:]).reinterpret_as_int()
    pos = pos + 4
    if pos + vlen > hs.length() { return PubInvalid(FieldValue) }
    pos = pos + vlen
    i = i + 1U
  }
  if pos != hs.length() { return PubInvalid(FieldValue) }
  let p = fs[0].data
  let w = fs[1].data
  Pub({
    topic: be_u64(p[0:8]),
    incarnation: p[8:24],
    partition: be_u16(p[24:26]),
    producer: be_u64(w[0:8]),
    epoch: be_u16(w[8:10]),
    sequence: be_u64(w[10:18]),
    key: key[4:],
    header_count: hcount,
    headers_raw: hs,
    value,
  })
}
