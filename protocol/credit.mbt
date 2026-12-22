/// CREDIT (0F) field decoder: subscription:U16, membership:U64, assignment:U64,
/// grant_seq:U64, credit_epoch:U64, mode:U8 (0 SET/1 ADD), count:U32, bytes:U32.
/// docs: D04/ADR-416.

///|
pub(all) struct CreditRequest {
  subscription : UInt
  membership : UInt
  assignment : UInt
  grant_seq : UInt
  credit_epoch : UInt
  mode : UInt
  count : UInt
  bytes : UInt
}

///|
pub enum CreditError {
  Body
  Meta
  FieldShape
  FieldValue
}

///|
pub enum CreditResult {
  Credit(CreditRequest)
  CreditInvalid(CreditError)
}

///|
pub fn parse_credit(body : BytesView) -> CreditResult {
  let (meta, value) = match parse_body(body) {
    Body(m, v) => (m, v)
    BodyInvalid(_) => return CreditInvalid(Body)
  }
  ignore(value)
  let fs = match parse_meta(meta) {
    Meta(f) => f
    MetaInvalid(_) => return CreditInvalid(Meta)
  }
  if fs.length() != 8 { return CreditInvalid(FieldShape) }
  let mut i = 0
  while i < 8 {
    if fs[i].tag != (i * 2 + 1).reinterpret_as_uint() { return CreditInvalid(FieldShape) }
    i = i + 1
  }
  if fs[0].data.length() != 2 || fs[1].data.length() != 8 || fs[2].data.length() != 8 || fs[3].data.length() != 8 || fs[4].data.length() != 8 || fs[5].data.length() != 1 || fs[6].data.length() != 4 || fs[7].data.length() != 4 { return CreditInvalid(FieldShape) }
  let mode = fs[5].data[0].to_uint()
  if mode > 1U { return CreditInvalid(FieldValue) }
  Credit({
    subscription: be_u16(fs[0].data),
    membership: be_u64(fs[1].data),
    assignment: be_u64(fs[2].data),
    grant_seq: be_u64(fs[3].data),
    credit_epoch: be_u64(fs[4].data),
    mode,
    count: be_u32(fs[6].data),
    bytes: be_u32(fs[7].data),
  })
}