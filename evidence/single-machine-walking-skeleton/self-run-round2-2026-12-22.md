# E2 round-2 self-run after the independent review fixes — 2026-12-22

SELF-RUN only (same executor). Not an independent re-verification and not the gate.

Baseline: work/rebuild @ HEAD after cce7687, 6c6bde1 and the F-06 credit follow-up.

- moon check --deny-warn --target native: exit 0
- moon test --target native: Total tests: 58, passed: 58, failed: 0
- moon build --target native: exit 0
- two fresh empty dirs (mortarmq-e2-fix10-run-a, -b): driver 8/8 PASS both, reconcile PASS both
  (records=1, last_message_id=...0001, key_value_byte_equal=true, commit.1 gen1 commit_end2 end120)
- probes (ad-hoc Node, same executor):
  - wrong-ack: wrong seq+delivery ACK-BAD, ack_floor stays 0; right seq wrong delivery ACK-BAD; correct D ACK-OK -> ack_floor 1
  - unauth declare/sub/credit: AUTH-REQUIRED, next session unchanged (SUB-BAD / PULL EMPTY)
  - byte-window: SUB count=1 bytes=1, PUB 4096B -> PULL EMPTY
  - message-id: 0A MSG seq=1 delivery=1 message_id=00000000000000000000000000000001 key=k1 value=v attempt=1 subscription=1
  - preack-restart: unacked persisted claim re-delivered after restart; second PULL before ACK EMPTY; ACK-OK -> floor 1 -> EMPTY
  - after-ack restart: PULL EMPTY
  - reader-pub: PUB-DENIED, no data.bin
  - ack fields: wrong subscription/topic/partition/group/member/membership/assignment/ownership ACK -> ACK-BAD, floor 0; correct full-field ACK -> ACK-OK, floor 1
  - sub-zero-credit: SUB(0,0) -> SUB-BAD, CREDIT_SET -> CREDIT-OK, PULL -> EMPTY (no bypass)
  - reader-after-writer: writer 120B then reader PUB -> PUB-DENIED, data.bin stays 120B
  - window boundary: MSG frame B=147 -> bytes 146 EMPTY, 147 MSG, 148 MSG
- auth-negative: CONNECT-BAD, dir before == after
- R2 early-pub-ok: driver 8/8 then timing witness CAUGHT (fault-key fallback; no data.bin)
- R3 auto echo: driver 8/8 then CAUGHT (no data.bin/witness), exit 0
- doc-lint 20 files / 62 links / 0 broken; boundary 50 source files / 0 problems

Still required: independent re-run + component-owner sign-off. gate-status stays PARTIAL.