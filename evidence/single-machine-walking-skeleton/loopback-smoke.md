# Single-machine loopback listener smoke

Date: 2026-12-21. State: PARTIAL — listener skeleton only, no protocol handler.

- Build: moon build --target native -> 3 executables; brokerlet main now uses moonbitlang/async 0.22.11.
- Run: moon run cmd/brokerlet 127.0.0.1:18080 -> prints "brokerlet listening on 127.0.0.1:18080"
- Client: Node net.connect(18080, 127.0.0.1) received exactly: "MORTARMQ BROKERLET SKELETON\n"
- The banner is a fixed string; CONNECT/auth/PUB/Store/PULL/MSG/ACK are NOT wired.

## After the PING handler
the listener reads exactly 12 bytes, accepts only the v1 PING example hex 000000080700000000010000, and replies PING-OK\n (Node net test observed). Any other bytes read get BAD-FRAME\n. Still no CONNECT/auth/PUB/Store/PULL/MSG/ACK.
