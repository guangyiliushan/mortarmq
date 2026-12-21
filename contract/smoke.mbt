///|
/// The first buildable unit of the reset root. It only proves the toolchain and
/// package layout load; it does not define a contract.
pub fn build_marker() -> String {
  "mortarmq"
}
