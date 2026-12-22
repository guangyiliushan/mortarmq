/// MSG (0A) S->C frame encoder: subscription:U16, P, G, item:D, attempt:U16,
/// message:I, key:B, headers:H, value as body. docs: D04/ADR-415/416.

///|
pub(all) struct MsgFields {
  request_id : UInt
  subscription : UInt
  topic : UInt
  incarnation : Bytes
  partition : UInt
  group_instance : Bytes
  member_id : UInt
  membership : UInt
  assignment : UInt
  ownership : UInt
  seq : UInt64
  delivery_id : UInt64
  attempt : UInt
  message_id : Bytes
  key : Bytes
  headers : Bytes
  value : Bytes
}

///|
fn mb_u16(v : UInt) -> Bytes {
  Bytes::makei(2, i => (v >> ((1 - i) * 8)).to_byte())
}

///|
fn mb_u32(v : UInt) -> Bytes {
  Bytes::makei(4, i => (v >> ((3 - i) * 8)).to_byte())
}

///|
fn mb_u64(v : UInt64) -> Bytes {
  Bytes::makei(8, i => (v >> ((7 - i) * 8)).to_uint().to_byte())
}

///|
fn mappend(out : Array[Byte], b : BytesView) -> Unit {
  let mut i = 0
  while i < b.length() { out.push(b[i]); i = i + 1 }
}

///|
fn mfield(tag : UInt, data : BytesView) -> Bytes {
  let out : Array[Byte] = []
  mappend(out, encode_uvar32(tag)[:])
  mappend(out, encode_uvar32(data.length().reinterpret_as_uint())[:])
  mappend(out, data)
  Bytes::from_array(out)
}

///|
pub fn encode_msg_frame(f : MsgFields) -> Bytes {
  let p_arr : Array[Byte] = []
  mappend(p_arr, mb_u64(f.topic.to_uint64())[:])
  mappend(p_arr, f.incarnation[:])
  mappend(p_arr, mb_u16(f.partition)[:])
  let p_bytes = Bytes::from_array(p_arr)
  let g_arr : Array[Byte] = []
  mappend(g_arr, f.group_instance[:])
  mappend(g_arr, mb_u64(f.member_id.to_uint64())[:])
  mappend(g_arr, mb_u64(f.membership.to_uint64())[:])
  mappend(g_arr, mb_u64(f.assignment.to_uint64())[:])
  mappend(g_arr, mb_u64(f.ownership.to_uint64())[:])
  let g_bytes = Bytes::from_array(g_arr)
  let d_arr : Array[Byte] = []
  mappend(d_arr, mb_u64(f.seq)[:])
  mappend(d_arr, mb_u64(f.delivery_id)[:])
  let d_bytes = Bytes::from_array(d_arr)
  let k_arr : Array[Byte] = []
  mappend(k_arr, mb_u32(f.key.length().reinterpret_as_uint())[:])
  mappend(k_arr, f.key[:])
  let k_bytes = Bytes::from_array(k_arr)
  let meta : Array[Byte] = []
  mappend(meta, mfield(1U, mb_u16(f.subscription))[:])
  mappend(meta, mfield(3U, p_bytes[:])[:])
  mappend(meta, mfield(5U, g_bytes[:])[:])
  mappend(meta, mfield(7U, d_bytes[:])[:])
  mappend(meta, mfield(9U, mb_u16(f.attempt))[:])
  mappend(meta, mfield(11U, f.message_id[:])[:])
  mappend(meta, mfield(13U, k_bytes[:])[:])
  mappend(meta, mfield(15U, f.headers[:])[:])
  let body : Array[Byte] = []
  mappend(body, encode_uvar32(meta.length().reinterpret_as_uint())[:])
  mappend(body, Bytes::from_array(meta)[:])
  mappend(body, encode_uvar32(f.value.length().reinterpret_as_uint())[:])
  mappend(body, f.value[:])
  let total = 6 + body.length()
  let out : Array[Byte] = []
  out.push((total >> 24).to_byte())
  out.push((total >> 16).to_byte())
  out.push((total >> 8).to_byte())
  out.push(total.to_byte())
  out.push(0x0A)
  out.push(0)
  out.push((f.request_id >> 24).to_byte())
  out.push((f.request_id >> 16).to_byte())
  out.push((f.request_id >> 8).to_byte())
  out.push(f.request_id.to_byte())
  mappend(out, Bytes::from_array(body)[:])
  Bytes::from_array(out)
}