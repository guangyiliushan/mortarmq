/// ACK ledger model: contiguous ack_floor / settled_floor plus sparse acked
/// and claimed sets. docs: 07 ADR-607, 01 INV-19.

///|
pub struct AckLedger {
  priv mut ack_floor : UInt64
  priv mut settled_floor : UInt64
  priv acked : Array[UInt64]
  priv claimed : Array[UInt64]
  priv mut version : UInt64
}

///|
fn contains_u64(a : Array[UInt64], x : UInt64) -> Bool {
  for v in a {
    if v == x { return true }
  }
  false
}

///|
pub fn AckLedger::new(start : UInt64) -> AckLedger {
  { ack_floor: start - 1UL, settled_floor: start - 1UL, acked: [], claimed: [], version: 0UL }
}

///|
pub fn AckLedger::ack_floor(self : AckLedger) -> UInt64 { self.ack_floor }

///|
pub fn AckLedger::settled_floor(self : AckLedger) -> UInt64 { self.settled_floor }

///|
pub fn AckLedger::next_seq(self : AckLedger) -> UInt64 { self.settled_floor + 1UL }

///|
pub fn AckLedger::version(self : AckLedger) -> UInt64 { self.version }

///|
pub fn AckLedger::set_version(self : AckLedger, v : UInt64) -> Unit { self.version = v }

///|
pub fn AckLedger::is_claimed(self : AckLedger, seq : UInt64) -> Bool { contains_u64(self.claimed, seq) }

///|
pub fn AckLedger::claim(self : AckLedger, seq : UInt64) -> Bool {
  if seq <= self.settled_floor { return false }
  if contains_u64(self.acked, seq) || contains_u64(self.claimed, seq) { return false }
  self.claimed.push(seq)
  self.version = self.version + 1UL
  true
}

///|
pub fn AckLedger::ack(self : AckLedger, seq : UInt64) -> Bool {
  if !contains_u64(self.claimed, seq) { return false }
  if contains_u64(self.acked, seq) { return false }
  self.acked.push(seq)
  while contains_u64(self.acked, self.ack_floor + 1UL) {
    self.ack_floor = self.ack_floor + 1UL
  }
  if self.ack_floor > self.settled_floor { self.settled_floor = self.ack_floor }
  self.version = self.version + 1UL
  true
}
///|
pub fn AckLedger::acked_list(self : AckLedger) -> Array[UInt64] { self.acked }

///|
pub fn AckLedger::claimed_list(self : AckLedger) -> Array[UInt64] { self.claimed }