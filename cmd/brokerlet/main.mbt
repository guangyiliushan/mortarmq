///|
/// Minimal single-machine brokerlet listener skeleton. It accepts a loopback
/// connection, reads the exact 12-byte PING frame from the v1 example and
/// answers a fixed banner; no other protocol handler or Store exists yet.
async fn serve_one(tcp : @socket.Tcp) -> Unit {
  let input = @io.Reader::read_exactly(tcp, 12) catch { _ => b"" }
  let reply = if input == b"\x00\x00\x00\x08\x07\x00\x00\x00\x00\x01\x00\x00" { "PING-OK\n" } else { "BAD-FRAME\n" }
  @io.Writer::write(tcp, reply) catch { _ => () }
  tcp.close()
}

///|
fn main {
  @async.run_async_main(async fn() {
    let args = @env.args()
    let addr = if args.length() > 1 { args[1] } else { "127.0.0.1:18080" }
    let server = @socket.TcpServer(@socket.Addr::parse(addr))
    println("brokerlet listening on " + addr)
    while true {
      let (tcp, _) = server.accept()
      serve_one(tcp)
    }
  })
}
