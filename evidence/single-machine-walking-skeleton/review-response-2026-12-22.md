# E2 independent review response — 2026-12-22

Baseline reviewed: c230db5. Verdict was 失败 (5 P0, 2 P1, 1 P2).

Fixes applied in this round:
- F-01: PUB reply now depends on execution result: non-writer gets PUB-DENIED (no side effect); writer path unchanged.
- F-02: session state (role_code, subscription_authorized, credit) reset at serve_session start;
  DECLARE/SUB/CREDIT require has_connected before any state change; message-group fields set on SUB.
- F-03: protocol.AckRequest now exposes its D items; ACK_OK only when ack seq+delivery equals pending claim's D
  (pending set from the MSG); wrong D rejected without ledger change. Driver reads real MSG D and ACKs it.
- F-04: PULL returns a real 0A MSG frame (MsgFields: subscription/P/G/D/attempt/message/key/headers/value);
  driver parses it and asserts message_id/key/value.
- F-05: credit reserve/settle use actual full MSG frame bytes (len(frame)), not 1; insufficient window blocks claim.
- F-06: AckLedger.is_claimed lets a persisted unacked claim be re-delivered after restart rather than blocking.
- F-07: single_machine_red_auto_echo now answers 0x0F too and returns a valid 0A frame (8/8 driver PASS, no data -> CAUGHT).
- F-08: independent-reverify baseline/counts (57 tests, 8/8), acceptance-cases status, gate-status metrics wording updated.
- signoff.md baseline fixed: 0b9bdde (matches contract-subset sha 9ccbee…/3141B).

Re-review still required; gate remains PARTIAL / not signed.
## Follow-up (same day)

- F-06 follow-up: a persisted unacked claim is re-delivered after restart only with a fresh
  credit reservation for the full MSG frame: `state.credit.reserve(1, need_bytes) && (was_claimed || state.ledger.claim(seq))`.
  A second PULL before ACK is EMPTY (reserved); ACK then ACK-OK and ack floor 1.
- F-02 follow-up: `msg_topic/msg_incarnation/msg_partition` assignments also require `has_connected`
  (unauthenticated PUB parse no longer touches state).
- Added an `AckLedger.is_claimed` unit test; moon test 58/58.
- Self-run probes after the fixes: wrong-ack -> ACK-BAD floor 0 then correct D ACK-OK floor 1;
  unauth declare/sub/credit -> AUTH-REQUIRED and no persisted effect; byte-window 1B -> EMPTY;
  message-id 0A MSG has message_id/key/value; preack-restart re-delivers claim; after-ack restart EMPTY;
  reader PUB-DENIED with no data.bin; auth-negative PASS; R3 auto echo CAUGHT.
- F-02 follow-up 2 (self red-team): a zero-window SUB returned SUB-BAD but had already set
  subscription_authorized and a zero credit window; a following CREDIT_SET then allowed PULL. The SUB
  condition now validates credit_count>0 && credit_bytes>0 before any state change (rejected SUB -> PULL EMPTY).
  Connected reader PUB's msg_* assignment also requires role_code==2.
- F-03 follow-up (self red-team): ACK now also compares subscription, topic, incarnation, partition, group_instance,
  member_id, membership, assignment and ownership against the authenticated subscription/pending delivery; mismatches
  are ACK-BAD and the ledger is unchanged. An accepted SUB now restores msg_topic/msg_incarnation (needed after a
  restart), and the driver's SUB group instance is 16B so the G fields agree.
- R2 follow-up: after F-04 the early-pub-ok path produced an empty 0A MSG (no data record) so the driver was not 8/8.
  In the fault build only, state keeps fault_key/fault_value and PULL falls back to them when the record is absent;
  driver 8/8 returns, and single_machine_red_early_pub still reports timing witness CAUGHT (no data.bin).
- Access-owner CONDITIONAL follow-up (A-03/A-04/A-05/A-06): store_api/contract-subset.md now lists the
  INSTALL/ACTIVATE/RENEW/RELEASE success points (03:184), defines the persistence point via docs 06:26 and
  05 §6.2, fixes the timeout citation (03:109/01:201) and notes Fault.effect (03:100, 03:109).
  New sha256 35b6e7716292c17c47aec4e5a0a2995edc4718f40701e81cc8e665a873eb8d71 (3874 B), baseline 0cfe9c5;
  signoff.md updated to that baseline/sha.
## Astra decision P0 follow-up (partial, 2026-12-22)

- Session vs responsibility: pending identity is now a claim-time snapshot (pending_topic/incarnation/partition/group/member/
  membership/assignment/ownership/sub); ACK compares against it (not current mutable fields), requires
  subscription_authorized, and a repeated CONNECT clears subscription authority/credit.
- ACK: seq/delivery_id decoded as full UInt64 (ack_be_u64, no 32-bit truncation); only mode=0, flags=0,
  item_count=1 is accepted (PROGRESS/batch is ACK-BAD). High-bit seq and PROGRESS probes pass.
- One outstanding: PULL requires pending_seq==0; second PULL before ACK is EMPTY. delivery_id = seq + claim_count,
  attempt = claim_count+1 (claim_count reloaded from claim.txt); after restart the redelivered D is seq1/delivery2.
- MSG: PUB headers (H incl. count byte) are preserved into the record and MSG; message_id is a 16-byte counter
  (0x...0001 then 0x...0100 at 256, not zero). data.bin now 120B, MSG frame B=147.
- Still NOT addressed from the Astra list: group name S vs 16-byte group instance I; PULL terminal OK/ERR;
  PULL max_bytes view checks; CREDIT subscription/grant_seq/epoch validation; persistence of attempt identity.
- Astra P0 #4 follow-up (group instance): accepted SUB derives the 16-byte group_instance I as sha256(group S)[0:16]
  (non-zero) instead of using S directly; driver ACK now echoes the P/G fields from the MSG (ackBody takes pRaw/gRaw),
  not fixed constants. Group instance for group "0123456789abcdef" = 9f9f5111f7b27a781f1f1ddde5ebc2dd.
- Astra P0 #3 follow-up: PULL now captures max_bytes/subscription, rejects max_count=0 (PULL-BAD) and blocks delivery
  when the full MSG frame exceeds max_bytes (EMPTY); CREDIT requires subscription_authorized plus
  subscription=1/membership/assignment and positive grant_seq/credit_epoch (SUB-BAD then CREDIT now CREDIT-BAD).
## Round2 independent re-verification response (baseline 1228e61 → after)

Round2 (gpt-6.1-sol, 1228e61) verdict 失败: 6 P0 (F-01..F-06) + 1 P1 (F-07). Later commits (not in that round's scope):
- 3402393: F-01 pending identity snapshot + subscription_authorized ACK gate + repeat CONNECT reset;
  F-02 seq/delivery UInt64 + mode/flags/item_count gate; F-03 one-outstanding PULL; F-04 headers + 16-byte message_id.
- 7da5a4f: F-04 group_instance = sha256(group S)[0:16].
- fed0da7: F-05 PULL subscription/max_count/max_bytes checks; F-06 partial CREDIT identity/positive checks.
- 90fa097: F-02 remaining UInt64 ACK identity fields (topic/member/membership/assignment/ownership) + test cu64 UInt64 helper.
Self-run probes after these: high-bit seq/delivery/topic/member/membership/assignment/ownership -> ACK-BAD; PROGRESS -> ACK-BAD;
cross-session ACK-BAD; duplicate PULL EMPTY; message_id 257 wide; headers echo; pullmax -> EMPTY; SUB-BAD then CREDIT-BAD.
Still open from round2: PULL terminal OK/ERR; group responsibility/attempt ledger (F-03); F-06 grant_seq/epoch continuity + replay
(F-06); F-07 duplicate ACK returns original success. This is self-run only; round2 did not re-test these commits.
Round2 follow-up (this commit): F-06 now requires subscription_authorized/subscription==1/membership/assignment/credit_epoch==1
and grant_seq continuous from 1, cached same-grant same-args returns original CREDIT-OK without re-applying; wrong grant99/epoch99
-> CREDIT-BAD. F-07 duplicate identical terminal ACK now ACK-OK with no ledger change (last_ack cache). credits probe passes.
Round2 F-05 follow-up: PULL now also requires its G.group_instance to equal the current subscription's derived group_instance
(state.msg_group = sha256(group S)[0:16]); driver computes the same hash for PULL G. Wrong-group PULL is not delivered.
Round2 F-04 follow-up: after a delivering PULL's MSG frame the server now emits the PULL terminal OK frame
(0x09, original_op=0x0B, status=0, result B(u32 sent, u32 bytes)); driver consumes/ignores the 0x09 frame between MSG and ACK.
Probe sees extra terminal bytes after MSG; driver 8/8 stays.