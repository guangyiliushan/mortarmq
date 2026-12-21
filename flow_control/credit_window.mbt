/// Dual-dimension subscription credit window candidate.
/// G = F + P + U + R, outstanding = P + U + R. Only CREDIT restores F;
/// an ACK/settle only moves U to R (returnable). Rejected old expectations
/// (whole-window zero, full return, ACK-implies-send) are not implemented.
/// docs: D08/ADR-701, ADR-702, AC-507

///|
pub struct CreditWindow {
  priv mut max_count : UInt32
  priv mut max_bytes : UInt32
  priv mut free_count : UInt32
  priv mut free_bytes : UInt32
  priv mut outstanding_count : UInt32
  priv mut outstanding_bytes : UInt32
  priv mut returnable_count : UInt32
  priv mut returnable_bytes : UInt32
}

///|
pub fn CreditWindow::new(max_count : UInt32, max_bytes : UInt32) -> CreditWindow {
  { max_count, max_bytes, free_count: max_count, free_bytes: max_bytes,
    outstanding_count: 0U, outstanding_bytes: 0U,
    returnable_count: 0U, returnable_bytes: 0U }
}

///|
pub fn CreditWindow::total_count(self : CreditWindow) -> UInt32 { self.max_count }

///|
pub fn CreditWindow::total_bytes(self : CreditWindow) -> UInt32 { self.max_bytes }

///|
pub fn CreditWindow::free_count(self : CreditWindow) -> UInt32 { self.free_count }

///|
pub fn CreditWindow::free_bytes(self : CreditWindow) -> UInt32 { self.free_bytes }

///|
pub fn CreditWindow::outstanding_count(self : CreditWindow) -> UInt32 { self.outstanding_count }

///|
pub fn CreditWindow::outstanding_bytes(self : CreditWindow) -> UInt32 { self.outstanding_bytes }

///|
pub fn CreditWindow::returnable_count(self : CreditWindow) -> UInt32 { self.returnable_count }

///|
pub fn CreditWindow::returnable_bytes(self : CreditWindow) -> UInt32 { self.returnable_bytes }

///|
pub fn CreditWindow::reserve(self : CreditWindow, count : UInt32, bytes : UInt32) -> Bool {
  if count > self.free_count || bytes > self.free_bytes { return false }
  self.free_count = self.free_count - count
  self.free_bytes = self.free_bytes - bytes
  self.outstanding_count = self.outstanding_count + count
  self.outstanding_bytes = self.outstanding_bytes + bytes
  true
}

///|
pub fn CreditWindow::settle(self : CreditWindow, count : UInt32, bytes : UInt32) -> Bool {
  if count > self.outstanding_count || bytes > self.outstanding_bytes { return false }
  self.returnable_count = self.returnable_count + count
  self.returnable_bytes = self.returnable_bytes + bytes
  true
}

///|
pub fn CreditWindow::credit_add(self : CreditWindow, count : UInt32, bytes : UInt32) -> Bool {
  if count > self.returnable_count || bytes > self.returnable_bytes { return false }
  self.returnable_count = self.returnable_count - count
  self.returnable_bytes = self.returnable_bytes - bytes
  self.free_count = self.free_count + count
  self.free_bytes = self.free_bytes + bytes
  self.outstanding_count = self.outstanding_count - count
  self.outstanding_bytes = self.outstanding_bytes - bytes
  true
}

///|
pub fn CreditWindow::credit_set(self : CreditWindow, total_count : UInt32, total_bytes : UInt32) -> Bool {
  if total_count < self.outstanding_count || total_bytes < self.outstanding_bytes { return false }
  self.max_count = total_count
  self.max_bytes = total_bytes
  self.free_count = total_count - self.outstanding_count
  self.free_bytes = total_bytes - self.outstanding_bytes
  true
}

///|
pub fn CreditWindow::release_partition(self : CreditWindow, count : UInt32, bytes : UInt32) -> Bool {
  if count > self.outstanding_count || bytes > self.outstanding_bytes { return false }
  self.outstanding_count = self.outstanding_count - count
  self.outstanding_bytes = self.outstanding_bytes - bytes
  self.free_count = self.free_count + count
  self.free_bytes = self.free_bytes + bytes
  true
}
