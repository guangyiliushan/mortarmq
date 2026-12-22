# Single-machine walking skeleton — gate status

Date: 2026-12-21. Status: PARTIAL. Not signed, not the gate.

## Proven so far (self-run; not exit evidence)

- [x] real loopback listener via moonbitlang/async and a 10-byte v1 header parser
- [x] one-connection sequence CONNECT -> PUB -> PULL -> MSG -> ACK -> PULL -> EMPTY (driver PASS 5/5)
- [x] CONNECT/PUB/PULL/ACK meta field decoders wired (parse_connect/parse_pub/parse_pull/parse_ack)
- [x] literal CONNECT token check: token must be tok; bad token -> CONNECT-BAD
- [x] non-CONNECT on a fresh connection -> AUTH-REQUIRED
- [x] publish_ok/ack_ok counters in metrics.txt = 1/1 after a PASS run
- [x] file visible/acked flag survives one process restart and PULL returns EMPTY
- [x] three order-witness red traces (model only); negative wire tests for bad body

## Partial progress toward exit items (not exit evidence; not passed)

- two independent empty directories: e2-a and e2-b both 5/5 PASS (partial loop only)
- DECLARE TOPIC_CREATE + SUB parse wired (DECLARE-OK / SUB-OK), credit_count/bytes fields parsed (no credit enforcement, no real authorization)
- claim marker claim.txt written on the MSG-producing PULL path before reply (no group ledger); ACK-after-group-commit still missing
- one docs/05 §2.1 record batch written to data.bin on PUB (one record: message_id 16B, visible_time, producer_seq, key, value); restart reads visible_tail from it (not a full durable Store yet)

## NOT done (still blocks calling this the gate)

- [ ] same event id key/value byte-identical comparison
- [ ] durable Store, record, sequence, message_id, visibility guarantee
- [ ] kill/restart reconciliation of on-disk records
- [ ] auth failure zero disk side effect under the real token-file ACL
- [ ] real business metric registry (metrics.txt is a minimal counter)
- [ ] must-red: stop business listener keep health endpoint; cut STORE_APPLY -> PUB_OK; auto echo cannot pass
- [ ] component-owner sign-off (still PENDING)

Only this status line and the sign-off state count: checkbox marks above are
not gate evidence.
