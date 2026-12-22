# Single-machine walking skeleton — gate status

Date: 2026-12-21. Status: PARTIAL. Contract sign-off 3/3 SIGNED 2026-12-22 (signoff.md) — not the gate.
2026-12-22: five P0 and two P1 from the independent review at c230db5 have fixes (cce7687, 6c6bde1) plus follow-up fixes (ACK identity fields; credit accounting on claimed redelivery; no state change on rejected SUB; PUB msg fields role-gated; R2 early-pub compat; contract-subset lease/persistence wording; Astra decision P0 partial: session snapshot, ACK 64-bit/mode gate, one-outstanding, headers/message_id) in the current head; 58 tests; re-review pending. Current review baseline: work/rebuild @ 5ae477a; contract-subset.md sha256 35b6e7716292c17c47aec4e5a0a2995edc4718f40701e81cc8e665a873eb8d71 (signoff.md:3).

All items below are self-run (same executor) unless stated. Independent re-run 2026-12-22 at 1228e61: 失败 (6 P0/1 P1; later commits not re-reviewed);
component-owner sign-off 3/3 SIGNED 2026-12-22 (signoff-2026-12-22.md). See self-run-evidence-index.md.

## Self-run evidence (not exit evidence)

- [x] real loopback listener (moonbitlang/async), 10-byte v1 header parser
- [x] one-connection sequence CONNECT -> PUB -> PULL -> MSG -> ACK -> PULL -> EMPTY
- [x] CONNECT/PUB/PULL/ACK/DECLARE/SUB meta field decoders wired
- [x] token-file ACL (config/single-machine.tokens): good -> CONNECT-OK; bad -> CONNECT-BAD, dir before == after
- [x] one-connection sequence with DECLARE/SUB/CREDIT: driver 8/8 PASS
- [x] data.bin v3 record batches (append; visible_tail restored), commit.0/1 128B witness (gen0 -> gen1 -> gen2), prefix_hash = SHA-256(data.bin)
- [x] group_ledger.bin ACK ledger snapshot (ack_floor/settled_floor/version/claimed), claim before MSG, ACK after ledger ack
- [x] metrics.txt: two business counters + 3 gauges (partition_last_seq, partition_depth, group_in_flight), partition_last_seq 1, partition_depth 0, group_in_flight 0
- [x] CREDIT 0F parse/wire: driver 8/8 PASS; ACK settles, CREDIT credit_add restores free (self-run)
- [x] topic authorization: DECLARE sets topic_declared; SUB requires it and sets subscription_authorized; PULL requires subscription_authorized; dual-window reserve/settle wired (self-run)
- [x] role-based ACL: role_code reader=1/writer=2 from token file; PUB requires writer, SUB requires role !=0; token now writer; driver 8/8 (self-run)
- [x] current-build two independent dirs: e2-final2-a/b 8/8 PASS + reconcile PASS (docs/…/two-directory-run-current.md)
- [x] must-red R1 admin /healthz 200 while admin-only driver times out; R2 early PUB_OK caught; R3 auto echo caught

## NOT done (still blocks calling this the gate)

- [x] independent re-run by a non-author: 2026-12-22 gpt-6.1-sol round2 at 1228e61 — 失败 (6 P0/1 P1)
- [x] component-owner sign-off: SIGNED 2026-12-22 (signoff.md)

- [ ] full durable Store guarantee (checkpoints/segments/etc. not complete; only record/witness slices)
- [ ] full metric registry (only 2 business counters; no scrape/label validation)
- [ ] remaining must-red from a real build (current three are script self-run only)

Only this status line and the sign-off state count: checkbox marks above are
not gate evidence.