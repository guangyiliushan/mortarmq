# Single-machine walking skeleton — six-operation contract subset

Navigation note only; docs/03 §3.2 is the authority.

| Operation | Use in the one-message loop | Required input | Success point / receipt |
|---|---|---|---|
| append | DATA: append one visible record; LEDGER: claim and ACK terminal events | ctx, log, fence, expected_end, batch, durability, guard? | Receipt{first?, next?, commit_index, applied_index, visible_tail, leader_epoch, durability, deduplicated}; PUB_OK only after the command is committed and applied and the visible result exists |
| read_range | fixed-view read of the visible record before send | ctx, log, from, until, max_records, max_bytes, min_commit | Page{items, next, snapshot_commit, pin, more}; for DATA snapshot_commit = visible_tail + 1 |
| stat | one consistent local snapshot for end/fence | ctx, log | head, applied_end, retained_read_base, visible_tail?, event_end?, role, fence_epochs, watermark, health, capabilities |
| lease | install / activate / renew / release the data partition service write right | ctx, p, action, grant, expected_fence, ttl_ms | (fence, phase, remaining_ms, install_proof); INSTALL: new fence durably committed by data majority -> install_proof; ACTIVATE: activation proof committed and applied -> active and new-end write allowed; RENEW: current holder in TTL with fresh grant and data-majority confirm; RELEASE: revokes current token, keeps epoch lower bound (03 §3.2, 03:184) |

The loop does not use truncate or replica_state; they remain part of the same six-operation boundary.

The persistence point (提交点) for these success points is docs/06:26: a conditional command under the current leader_epoch that reaches the chosen durability threshold and fixes the committed prefix; success also requires it applied and the result acknowledged. For the single-machine strong tier this is data fsync then the docs/05 §6.2 two-slot 128-byte commit witness, then apply.

## State-write ownership and success time point (must be signed before the gate)

| Point | Owner writes | Success means |
|---|---|---|
| PUB_OK | DATA partition owner via append | record committed AND applied to a visible position; current fence and writable state checked |
| claim before send | group log owner via LEDGER append | claim committed and applied before the MSG is sent |
| ACK_OK | group log owner via LEDGER append | group state committed and applied before the reply |
| PULL/read | read_range over a fixed view | no cursor move, no delivery right |
| service right | lease | only data-partition service right; never group consumption right |

## Required sign-off (still pending)

Sign-off has three items: interface (input, return, persistence point and rejection semantics), state write ownership, and success time point. A signature binds to the committed text: record the baseline commit and the SHA-256 of this file in the Signer field.

| Role | Item | State |
|---|---|---|
| access component owner | interface / state write ownership / success time point for the gate | PENDING |
| storage component owner | interface / state write ownership / success time point for the gate | PENDING |
| group log (coordinator) component owner | state write ownership for the claim before send and ACK_OK rows (LEDGER) | PENDING |

## Failure mapping (for the minimal loop; part of the interface sign-off)

Every Fault carries effect ∈ NOT_APPLIED | UNKNOWN | COMMITTED(receipt) (03:100, 03:109).

- append: END_CHANGED, SEQ_CONFLICT, STALE_OWNER, FENCED, EXPIRED, FULL, NO_QUORUM, IO, TIMEOUT.
- read_range: CATCHUP, OUT_OF_RANGE(base), TOO_SMALL(required), CORRUPT.
- stat: NOT_FOUND, DENIED, IO.
- lease: FENCED, EXPIRED, NO_QUORUM, DENIED, TIMEOUT.
- Unknown result after timeout is UNKNOWN, not "not written" (03 §3.1 at 03:109; 01:201).
- auth failure: zero acceptance and zero disk side effect.
