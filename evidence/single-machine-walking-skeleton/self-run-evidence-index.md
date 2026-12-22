# E2 single-machine walking skeleton — self-run evidence index

Date: 2026-12-21; updated 2026-12-22. Baseline: work/rebuild @ HEAD (run git rev-parse HEAD).
All evidence is SELF-RUN: no independent re-run, no component-owner signature. This is NOT the gate.

| E2 exit item | evidence | self-run |
|---|---|---|
| two empty dirs, true loopback, CONNECT→auth→PUB→Store→PULL→MSG→ACK | two-directory-run-current.md (cbee53b, driver 8/8 both, reconcile PASS); single-dir 8/8 after role change | PASS |
| topic created, subscription authorized, dual window configured | DECLARE -> topic_declared; SUB -> subscription_authorized; CreditWindow; PULL reserve; ACK settle; CREDIT 0F; role_code writer=2 PUB only | PARTIAL |
| PUB after persistent commit + apply | data.bin batch + commit witness + sha256 prefix | PASS |
| claim before send; ACK after group commit | ack_ledger claim -> pull_deliver -> MSG; ack -> ACK-OK; group_ledger.bin | PASS |
| same event id key/value byte-identical | reconcile key_value_byte_equal=true | PASS |
| exactly one publish/confirm; business metric | produced_total 1, delivered_total 1 + 3 gauges | PASS |
| force kill after ACK, restart, same group pulls zero | restart recheck CONNECT+PULL -> EMPTY | PARTIAL |
| auth failure then PUB: zero disk side effect | single_machine_auth_negative.mjs; before==after | PASS |
| must-red R1 stop listener keep /healthz | admin-only: health 200, driver timeout exit1 | PASS |
| must-red R2 early PUB_OK | single_machine_red_early_pub.mjs catches produced=1 no data.bin | PASS |
| must-red R3 auto echo / in-process direct call | single_machine_red_auto_echo.mjs: driver PASS no data/witness -> CAUGHT | PASS |
| component-owner sign-off | signoff.md PENDING (unassigned) | 未做 |

2026-12-22 after fixes (cce7687, 6c6bde1 + F-06 credit follow-up): 58/58 tests; two fresh dirs driver 8/8 + reconcile PASS; wrong-ack, unauth declare/sub/credit, byte-window, message-id, preack-restart, after-ack restart, reader PUB-DENIED, auth-negative, R3 auto-echo all PASS (self-run, not independent).

Full details: gate-status.md, loopback-smoke.md, two-directory-run-current.md, self-run-round2-2026-12-22.md.