///|
/// In-memory placeholder state for the single-machine walking skeleton.
/// It proves an op-shaped sequence can run over the listener; it is not a
/// store, not a ledger and gives no durability or visibility guarantee.
struct LoopState {
  mut visible_tail : UInt64
  mut acked : UInt64
}

///|
async fn serve_one(tcp : @socket.Tcp, state : LoopState) -> Unit {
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
  let reply = if head[4] == b'\x01' { "CONNECT-OK\n" } else if head[4] == b'\x03' { state.visible_tail = state.visible_tail + 1UL; "PUB-OK\n" } else if head[4] == b'\x0B' { if state.visible_tail > state.acked { "MSG\n" } else { "EMPTY\n" } } else if head[4] == b'\x05' { state.acked = state.acked + 1UL; "ACK-OK\n" } else if head[4] == b'\x07' { "PING-OK\n" } else { "BAD-FRAME\n" }
  @io.Writer::write(tcp, reply) catch { _ => () }
  tcp.close()
}

///|
fn main {
  @async.run_async_main(async fn() {
    let args = @env.args()
    let addr = if args.length() > 1 { args[1] } else { "127.0.0.1:18080" }
    let server = @socket.TcpServer(@socket.Addr::parse(addr))
    let state = LoopState::{ visible_tail: 0UL, acked: 0UL }
    println("brokerlet listening on " + addr)
    while true {
      let (tcp, _) = server.accept()
      serve_one(tcp, state)
    }
  })
}
