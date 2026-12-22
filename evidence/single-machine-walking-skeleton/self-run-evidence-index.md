# E2 single-machine walking skeleton — self-run evidence index

Date: 2026-12-21. Baseline: work/rebuild @ b93677e. All evidence is SELF-RUN:
no independent re-run, no component-owner signature. This is NOT the gate.

| E2 exit item | evidence | self-run |
|---|---|---|
| two empty dirs, true loopback, CONNECT→auth→PUB→Store→PULL→MSG→ACK | two-directory-run-current.md; driver 7/7 both; reconcile PASS | PASS |
| topic created, subscription authorized, dual window configured | DECLARE/SUB parse; CreditWindow from SUB; PULL reserve(1,1), ACK settle; CREDIT 0F credit_add; driver 8/8; topic_declared/subscription_authorized wired; driver 8/8 | PARTIAL |
| PUB after persistent commit + apply | data.bin batch + commit witness + sha256 prefix | PASS |
| claim before send; ACK after group commit | ack_ledger claim -> pull_deliver -> MSG; ack -> ACK-OK; group_ledger.bin | PASS |
| same event id key/value byte-identical | reconcile key_value_byte_equal=true | PASS |
| exactly one publish/confirm; business metric | produced_total{topic="t"} 1, delivered_total{topic="t"} 1 | PASS |
| force kill after ACK, restart, same group pulls zero | restart recheck CONNECT+PULL -> EMPTY (earlier ledger session) | PARTIAL |
| auth failure then PUB: zero disk side effect | single_machine_auth_negative.mjs; before==after | PASS |
| must-red R1 stop listener keep /healthz | admin-only: health 200, driver timeout exit1 | PASS |
| must-red R2 early PUB_OK | single_machine_red_early_pub.mjs catches produced=1 no data.bin | PASS |
| must-red R3 auto echo / in-process direct call | single_machine_red_auto_echo.mjs: driver PASS but no data.bin/witness -> CAUGHT | PASS |
| component-owner sign-off | signoff.md PENDING (unassigned) | 未做 |

Full details: gate-status.md, loopback-smoke.md, two-directory-run-current.md.