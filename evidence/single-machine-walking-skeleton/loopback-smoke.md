# Single-machine loopback listener smoke

Date: 2026-12-21. State: PARTIAL — listener skeleton only, no protocol handler.

- Build: moon build --target native -> 3 executables; brokerlet main now uses moonbitlang/async 0.22.11.
- Run: moon run cmd/brokerlet 127.0.0.1:18080 -> prints "brokerlet listening on 127.0.0.1:18080"
- Client: Node net.connect(18080, 127.0.0.1) received exactly: "MORTARMQ BROKERLET SKELETON\n"
- The banner is a fixed string; CONNECT/auth/PUB/Store/PULL/MSG/ACK are NOT wired.
