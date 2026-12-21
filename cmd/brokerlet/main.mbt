///|
/// Minimal single-machine brokerlet listener skeleton. It reads the v1
/// 10-byte header, checks the length bound and the op byte, and answers a
/// fixed string for PING and CONNECT only. No auth, no Store, no other op.
async fn serve_one(tcp : @socket.Tcp) -> Unit {
  let head = @io.Reader::read_exactly(tcp, 10) catch { _ => b"" }
  if head.length() < 10 {
    tcp.close()
    return
  }
  let n = (head[0].to_uint() << 24) + (head[1].to_uint() << 16) + (head[2].to_uint() << 8) + head[3].to_uint()
  if n < 8U || n > 16777216U {
    @io.Writer::write(tcp, "BAD-FRAME\n") catch { _ => () }
    tcp.close()
    return
  }
  let rest = @io.Reader::read_exactly(tcp, n.reinterpret_as_int() - 6) catch { _ => b"" }
  ignore(rest)
  let reply = if head[4] == b'\x07' { "PING-OK\n" } else if head[4] == b'\x01' { "CONNECT-OK\n" } else { "BAD-FRAME\n" }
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
