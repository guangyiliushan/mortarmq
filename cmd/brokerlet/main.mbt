///|
/// Minimal single-machine brokerlet listener skeleton. It accepts a loopback
/// connection and writes a fixed banner; the protocol handler is not wired.
fn main {
  @async.run_async_main(async fn() {
    let args = @env.args()
    let addr = if args.length() > 1 { args[1] } else { "127.0.0.1:18080" }
    let server = @socket.TcpServer(@socket.Addr::parse(addr))
    println("brokerlet listening on " + addr)
    while true {
      let (tcp, _) = server.accept()
      @io.Writer::write(tcp, "MORTARMQ BROKERLET SKELETON\n") catch { _ => () }
      tcp.close()
    }
  })
}
