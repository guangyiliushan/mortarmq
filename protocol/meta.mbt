/// Generic meta TLV: (tag:uvar32 | size:uvar32 | field)*.
/// Tags must be strictly ascending; field bounds must fit the meta slice.
/// Callers decide which unknown tags are refused (odd) or skipped (even).
/// docs: D04/ADR-416.

///|
pub(all) struct MetaField {
  tag : UInt
  data : BytesView
}

///|
pub enum MetaError {
  BadUvar
  FieldOutOfBound
  TagOrder
}

///|
pub enum MetaResult {
  Meta(Array[MetaField])
  MetaInvalid(MetaError)
}

///|
pub fn parse_meta(meta : BytesView) -> MetaResult {
  let fields : Array[MetaField] = []
  let mut pos = 0
  let mut last_tag = 0U
  let mut first = true
  while pos < meta.length() {
    let tag = match decode_uvar32(meta[pos:]) {
      Uvar(v, n) => { pos = pos + n; v }
      UvarInvalid(_) => return MetaInvalid(BadUvar)
    }
    if !first && tag <= last_tag { return MetaInvalid(TagOrder) }
    first = false
    last_tag = tag
    let size = match decode_uvar32(meta[pos:]) {
      Uvar(v, n) => { pos = pos + n; v }
      UvarInvalid(_) => return MetaInvalid(BadUvar)
    }
    let end = pos + size.reinterpret_as_int()
    if end > meta.length() { return MetaInvalid(FieldOutOfBound) }
    fields.push({ tag, data: meta[pos:end] })
    pos = end
  }
  Meta(fields)
}
