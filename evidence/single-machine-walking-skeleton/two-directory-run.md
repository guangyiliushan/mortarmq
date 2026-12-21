# Two independent-directory loopback run

Date: 2026-12-21. Both directories were empty before start.

| dir | driver result | files after |
|---|---|---|
| C:/Users/guang/AppData/Local/Temp/mortarmq-e2-a | 5/5 PASS (CONNECT-OK, PUB-OK, MSG, ACK-OK, EMPTY) | acked.txt last_key.bin last_value.bin metrics.txt visible.txt; metrics publish_ok=1 ack_ok=1 |
| C:/Users/guang/AppData/Local/Temp/mortarmq-e2-b | 5/5 PASS (same) | same; metrics publish_ok=1 ack_ok=1 |

Same result from two fresh state directories. Still only the partial loop:
no DECLARE/SUB, no group ledger, no durable Store, no message_id.
