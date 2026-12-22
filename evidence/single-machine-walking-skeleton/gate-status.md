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

- two independent empty directories: e2-a and e2-b both 5/5 PASS (old partial loop); current build: e2-final-a/b both 7/7 PASS + reconcile PASS (two-directory-run-current.md, self-run)
- DECLARE TOPIC_CREATE + SUB parse wired (DECLARE-OK / SUB-OK), credit_count/bytes fields parsed (no credit enforcement, no real authorization)
- claim marker claim.txt written on the MSG-producing PULL path before reply (no group ledger); ACK-after-group-commit still missing
- docs/05 §2.1 record batches append to data.bin on PUB and restart reads visible_tail from them (two runs: 2 batches 238B, acked=2; restart PULL EMPTY; not a full durable Store yet)
- commit.0/commit.1 128B commit witness: startup genesis gen0, after PUB writes alternate slot gen+1 (commit_end=new_tail+1, applied_end=old visible+1, visible_tail=old, end_byte=new byte len, prefix_hash=SHA-256(data.bin)); startup checks same-generation dual-slot content and prefix_hash/commit_end
- group/ack_ledger.mbt ACK ledger wired: PULL claims ledger.next_seq, ACK acks and sets acked=ack_floor; group_ledger.bin snapshot (ack_floor settled_floor version claimed) written on claim/ack and loaded at startup
- tools/single_machine_reconcile.mjs: records=2 last_message_id=...002 key_value_byte_equal=true witness commit.0 gen2 commit_end3 end238 sha match -> reconcile PASS (self-run)
- token-file ACL: config/single-machine.tokens (digest sha256) authorizes tenant a ns n reader; driver PASS; bad token -> CONNECT-BAD and dir before==after (commit.0/1 only) -> auth-negative PASS; valid_token_file rejects duplicate digest/unknown role/empty field (self-run)
- telemetry/metric_registry.mbt: 15 ADR-801 metric defs + render_business; metrics.txt now Prometheus lines produced_total{topic="t"} 1 / delivered_total{topic="t"} 1 after driver (self-run)
- must-red R2: brokerlet arg early-pub-ok skips data.bin but driver PASS; produced=1 with no data.bin -> red check caught (tools/single_machine_red_early_pub.mjs exit0; self-run)- must-red R1: admin /healthz on args[5] returns 200 OK; args[6]=admin-only keeps health 200 but driver timeout exit1 -> loop fails (self-run)- must-red R3: single_machine_red_auto_echo.mjs: in-process auto-echo server passes the driver 7/7 with no data.bin/witness -> cannot fill persistence evidence (self-run)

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
