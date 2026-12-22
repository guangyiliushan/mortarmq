# Two independent-directory loopback run — current build

Date: 2026-12-21. Baseline: work/rebuild @ 9018217 (code before this note).

Both directories were empty before start and used config/single-machine.tokens.

| dir | driver result | reconcile |
|---|---|---|
| %TEMP%/mortarmq-e2-final-a | 7/7 PASS: CONNECT-OK, DECLARE-OK, SUB-OK, PUB-OK, MSG, ACK-OK, EMPTY | records=1, last_message_id=...0001, key_value_byte_equal=true, commit.1 gen1 commit_end2 end119 — PASS |
| %TEMP%/mortarmq-e2-final-b | same | same — PASS |

Each dir: data.bin 119, commit.0/1 128 each, group_ledger.bin 36,
acked.txt 1, claim.txt 1, metrics.txt 105, last_key.bin 2, last_value.bin 1,
visible.txt 1. Self-run only.