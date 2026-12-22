# Two independent-directory loopback run — current build

Date: 2026-12-21. Baseline: work/rebuild @ cbee53b.

Both directories were empty before start and used config/single-machine.tokens.

| dir | driver result | reconcile |
|---|---|---|
| %TEMP%/mortarmq-e2-final2-a | 8/8 PASS: CONNECT-OK, DECLARE-OK, SUB-OK, PUB-OK, MSG, ACK-OK, CREDIT-OK, EMPTY | records=1, last_message_id=...0001, key_value_byte_equal=true, commit.1 gen1 commit_end2 end119 — PASS |
| %TEMP%/mortarmq-e2-final2-b | same | same — PASS |

Self-run only.