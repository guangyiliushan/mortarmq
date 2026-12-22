# Single-machine loopback listener smoke

Date: 2026-12-21. State: PARTIAL — listener skeleton only, no protocol handler.

- Build: moon build --target native -> 3 executables; brokerlet main now uses moonbitlang/async 0.22.11.
- Run: moon run cmd/brokerlet 127.0.0.1:18080 -> prints "brokerlet listening on 127.0.0.1:18080"
- Client: Node net.connect(18080, 127.0.0.1) received exactly: "MORTARMQ BROKERLET SKELETON\n"
- The banner is a fixed string; CONNECT/auth/PUB/Store/PULL/MSG/ACK are NOT wired.

## After the PING handler
the listener reads exactly 12 bytes, accepts only the v1 PING example hex 000000080700000000010000, and replies PING-OK\n (Node net test observed). Any other bytes read get BAD-FRAME\n. Still no CONNECT/auth/PUB/Store/PULL/MSG/ACK.

## After the 10-byte header handler
the listener now parses the 10-byte v1 header (length check 8..16777216), reads the rest, and answers PING op 0x07 with PING-OK\n and CONNECT-shape op 0x01 with CONNECT-OK\n (Node loopback tested using 000000080100000000010000). This is a shape check only: the CONNECT body is not decoded and auth is not implemented.

## After the op-shaped state loop
One process memory state: op 0x01 -> CONNECT-OK; 0x03 -> PUB-OK (visible_tail=1); 0x0B -> MSG then after 0x05 ACK -> ACK-OK -> 0x0B -> EMPTY; 0x07 -> PING-OK; unknown -> BAD-FRAME. Node loopback observed the whole sequence.
This is NOT the gate: no body-field decoding, no auth, no durable Store, no metrics, no restart. State is in-memory and dies with the process.

## After the file-backed visible/acked flag
With the state dir arg: first run CONNECT->PUB->PULL gives MSG, ACK->ACK-OK, PULL->EMPTY; both flag files written (visible.txt=1, acked.txt=1). Stop the process, start it again with the same dir: PULL -> EMPTY. This is a tiny file flag, NOT a durable Store: no record, no ledger, no seq, no message id, no crash safety promise.

## External driver
The external loopback driver is tools/single_machine_driver.mjs (node tools/single_machine_driver.mjs 127.0.0.1:18080). It printed PASS for 01 CONNECT-OK -> 03 PUB-OK -> 0B MSG -> 05 ACK-OK -> 0B EMPTY and exit 0 against a fresh state dir. The driver only builds the op-shaped 12-byte frames; it does not encode the real body fields.

## After wiring the real CONNECT decoder
The brokerlet now decodes CONNECT through protocol.decode_frame + protocol.parse_connect (10-field meta table). The driver sends a real CONNECT body and still gets CONNECT-OK; the old 2-byte op-shaped CONNECT gets CONNECT-BAD. The other ops (PUB/PULL/ACK) remain op-shaped and do not decode fields.

## After wiring the real PUB decoder
The brokerlet now decodes PUB through protocol.parse_pub (P/W/key/headers). `tools/single_machine_driver.mjs` sends the real 4-tag PUB body and still gets PUB-OK; the full CONNECT→PUB→PULL→MSG→ACK→EMPTY sequence PASSes. PULL and ACK remain op-shaped.

## After wiring the real PULL decoder
The brokerlet now decodes PULL through protocol.parse_pull (5-tag table). The driver sends the real PULL body (subscription=1, G 48 bytes, max_count=1, max_bytes=1024, wait=0) and the full sequence still PASSes. ACK remains op-shaped.

## After wiring the real ACK decoder
The brokerlet now decodes ACK through protocol.parse_ack (6-tag table incl. A(D) one item) and answers ACK-BAD for invalid. The driver sends the real ACK body. CONNECT, PUB, PULL, ACK now all parse their full meta field tables; the full sequence still PASSes.

## After the per-connection session loop
One TCP connection now carries multiple frames: driver runs CONNECT → PUB → PULL → ACK → PULL on one connection and all five replies PASS (one-connection sequence). A fresh connection that sends PUB before CONNECT gets AUTH-REQUIRED and changes no state. `has_connected` only means a CONNECT field body parsed; it is not credential auth.

## After the minimal token check
CONNECT now requires the parsed token bytes to be exactly "tok" (tenant/namespace are not checked). Valid driver still PASSes; a CONNECT with token "bad" gets CONNECT-BAD. This is a literal token check, not the token-file/ACL authorization of the design.

## After adding the simple counters/metrics file
LoopState has publish_ok and ack_ok; successful PUB and ACK write publish_ok=N ack_ok=M to metrics.txt. After the one-connection driver run: metrics.txt = publish_ok=1 ack_ok=1. This is a minimal business counter, not the full metric registry.

## After capturing PUB key/value
A successful PUB now writes parsed key bytes to last_key.bin and value bytes to last_value.bin. After the driver run those files are b"k1" and b"v" (the driver sent exactly those bytes): a byte-identical round trip. A real message_id was not synthesized.

## After wiring DECLARE TOPIC_CREATE
The driver now sends DECLARE action1 TOPIC_CREATE after CONNECT on the same connection: response DECLARE-OK, then the previous four steps. Full sequence is 6/6 PASS. SUB authorization and dual-window config are not implemented.

## After wiring the SUB decoder
The driver now sends SUB op 0x04 after DECLARE (topic5, incarnation16, partition FFFF, group g1, member1, mode0/life0/start0, credit_count256 credit_bytes2097152) and gets SUB-OK; sequence is 7/7 PASS. The dual-window numbers are parsed but no credit enforcement exists.

## After the claim marker
A MSG-producing PULL (visible_tail>acked) now writes claim.txt=claim_count (observed 1) before the MSG reply; this stands for claim-before-send. There is no group ledger or real ACK commit ordering yet.

## After the record batch file

A successful PUB now builds a docs/05 §2.1 v3 record batch (64 B header +
one record, CRC32C; message_id 16 B, visible_time, producer_seq, key, value)
and writes it to data.bin (sync=Full) before PUB-OK. Restart reads the record
batch to set visible_tail; one connection then PULL gives EMPTY (acked.txt).
Observed: data.bin 119 bytes, format 3, codec 0, count 1. This is one record
batch file, not a durable Store: no append/commit witness, no group ledger.
## After the appendable record batch file

PUB now appends a second v3 record batch (base_offset = visible_tail) to data.bin
instead of overwriting. After two driver runs data.bin is 238 bytes (two
119-byte batches, base_offset 0 and 1), acked.txt=2, metrics publish_ok=2
ack_ok=2. Restart reads both batches to set visible_tail=2 and CONNECT + PULL
returns EMPTY. Still no commit witness, group ledger or visibility rule beyond
this file.
## After the commit witness codec

store_native/commit_witness.mbt adds the docs/05 §6.2 128-byte witness
codec (magic MMQS, format 3, slot, generation, log_id, commit_end,
applied_end, visible_tail, segment_generation, end_byte, prefix_hash,
CRC32C) and the generation-0 initial value (commit_end/applied_end=1,
prefix_hash=SHA-256 empty). Pure codec only: the two-slot rotation and
write-before-apply wiring are not done yet.
## After the commit witness wiring

Startup with no witness writes commit.0 (slot 0, gen 0) and commit.1
(slot 1, gen 0): commit_end/applied_end=1, visible_tail=0, end_byte=0.
After one driver run commit.1 = gen 1, commit_end 2, applied_end 1,
visible_tail 0, end_byte 119. After restart and a second driver run
commit.0 = gen 2, commit_end 3, applied_end 2, visible_tail 1,
end_byte 238; commit.1 keeps gen 1. Restart picks the highest generation.
prefix_hash is still zeroed and no cross-slot same-generation check is done.
## After the SHA-256 prefix hash

store_native/sha256.mbt adds SHA-256 (standard vectors empty/abc/long pass);
the PUB witness now sets prefix_hash = SHA-256(data.bin) and matches the
file bytes (data sha cc48e049... matches witness[88:120]). The initial
witness still carries SHA-256 of the empty string. Same-generation dual-slot
consistency check is still not done.
## After the dual-slot consistency check

startup now compares the two decoded witnesses when they share a generation:
same_witness_content requires every field except slot/CRC to match; a
mismatch prints "commit witness conflict" and returns without serving. It
also checks chosen.prefix_hash == SHA-256(data.bin) and commit_end ==
visible_tail + 1. One driver run + restart recheck still passes (EMPTY).
A missing/invalid slot is still skipped rather than halted.
## After the ACK ledger model

group/ack_ledger.mbt adds the docs/07 ADR-607 ACK ledger model:
ack_floor / settled_floor / next_seq plus sparse acked and claimed sets.
Out-of-order 43,41 leaves floor 41, next_seq 42; ack 42 advances to 43
and next_seq 44; duplicate claim and ack without claim are rejected.
Pure model only; not wired into brokerlet.
## After wiring the ACK ledger model

brokerlet now holds a group.AckLedger (start 1). PULL claims
ledger.next_seq() before replying MSG (pull_deliver gates the reply); ACK
acks that seq and sets state.acked = ledger.ack_floor(). Startup replays
acked 1..n (claim+ack) to rebuild the ledger. One driver + restart recheck
still PASS, and a second driver after restart goes 2 -> 3 (acked.txt 2).
Still no separate group ledger file or persistent claims.
## After the group ledger snapshot file

group/ledger_snapshot.mbt encodes ack_floor, settled_floor, version and
the claimed list (28 B header + 8 B per claim). brokerlet writes
group_ledger.bin on claim and ack; startup loads it (then replays acked
1..n). After one driver: 36 B, af 1, sf 1, ver 2, n 1, claimed 1.
After restart and a second driver: 44 B, af 2, sf 2, ver 4, n 2. Still
no committed group-log command index beyond the ledger version.
## After the reconcile check

tools/single_machine_reconcile.mjs decodes data.bin, checks base_offset
continuity, key/value == last_key.bin/last_value.bin (byte equal), message_id
uniqueness, and the highest witness (commit_end = records+1, end_byte =
data length, prefix_hash = sha256). On the two-run state: records=2,
last_message_id=...0002, key_value_byte_equal=true, witness commit.0 gen2
commit_end3 end238; reconcile PASS. Self-run only.
## After the token-file ACL

config/single-machine.tokens holds digest<TAB>tenant<TAB>principal<TAB>namespace<TAB>role
for token "tok" (sha256 1a7674...). CONNECT now calls auth.is_authorized on
the file bytes instead of a literal token compare. With the file: driver
7/7 PASS. tools/single_machine_auth_negative.mjs sends token "bad" ->
CONNECT-BAD; the state dir before and after is identical (commit.0/1 only).
valid_token_file rejects duplicate digest, unknown role, empty field and non-64 hex digest (tests added); is_authorized rejects the whole file when invalid.
## After the metric registry

telemetry/metric_registry.mbt registers the 15 docs/09 ADR-801 core
metric defs; render_business emits the two E2 business counters in
Prometheus text. After a driver run metrics.txt is:
mortarmq_topic_messages_produced_total{topic="t"} 1 and
mortarmq_topic_messages_delivered_total{topic="t"} 1. Full scrape,
labels validation and other 13 metrics not wired.
## After the R2 must-red control

brokerlet arg 5 = early-pub-ok makes PUB return PUB-OK after only bumping
visible_tail/metrics (no data.bin, no witness). The external driver still
PASSes; tools/single_machine_red_early_pub.mjs sees produced=1 and no
data.bin -> "timing witness CAUGHT early PUB_OK" exit0. Other two must-red
controls not done.
## After the R1 must-red control

brokerlet optional args[5] is an admin listener that answers any request
with HTTP 200 OK; after args[6]=admin-only the admin /healthz stays 200
while the business driver times out (exit1) -> loop fails. Normal mode
still driver PASS. No real /healthz state, no TLS; other must-red (auto
echo) not done.
## After the R3 auto-echo must-red control

tools/single_machine_red_auto_echo.mjs starts an in-process net server that
answers the driver sequence with fixed OK lines (no Store/data.bin/witness).
The driver PASSes 7/7; the server has no persistence, so it cannot fill the
evidence -> CAUGHT. This is the last of the three must-red controls.
## After the dual-credit-window wiring

SUB now sets state.credit = flow_control.CreditWindow::new(credit_count,
credit_bytes) (zero window rejects SUB); PULL requires free_count > 0 and
reserves (1,1) before claim; ACK settle moves the unit to returnable.
Driver 7/7 PASS. Topic authorization and CREDIT frame still not wired.
## After the CREDIT frame

protocol/credit.mbt adds the 0F CREDIT decoder (8 tags: subscription,
membership, assignment, grant_seq, credit_epoch, mode, count, bytes).
brokerlet handles 0F: mode 1 -> credit_add, mode 0 -> credit_set; replies
CREDIT-OK. Driver sequence now includes CREDIT after ACK: 8/8 PASS.
## After the topic authorization wiring

DECLARE action1 sets state.topic_declared; SUB is accepted only when
topic_declared (sets subscription_authorized); PULL also requires
subscription_authorized. Driver 8/8 PASS. Role-based ACL on operations
still not applied (token file role is checked only for CONNECT).
## After the metric registry expansion

render_e2 now emits five lines: the two business counters plus
mortarmq_partition_last_seq{topic="t",partition="0"} 1,
mortarmq_partition_depth{topic="t",partition="0"} 0 and
mortarmq_group_in_flight{topic="t",group="g"} 0 after a driver run.
Still no scrape endpoint or label validation; other core metrics absent.
## After the role-based operation ACL

auth.role_code returns 1 reader / 2 writer from the token file; brokerlet
stores it at CONNECT. PUB requires role_code == 2 (writer); SUB requires
role_code != 0. config/single-machine.tokens role changed reader->writer;
driver 8/8 PASS.