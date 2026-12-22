# Single-machine walking skeleton — sign-off sheet

Baseline: work/rebuild @ 300adaa · contract-subset.md sha256 9ccbee008d7d66ec0d14c6bb9343af2f5993fdbbb821ffd75f83088cf8f4ff1e

| Role | Field | Signer | State |
|---|---|---|---|
| access component owner | interface (input / return / persistence point / rejection semantics), state write ownership, success time point | (unassigned) | PENDING |
| storage component owner | interface (input / return / persistence point / rejection semantics), state write ownership, success time point | (unassigned) | PENDING |
| group log (coordinator) component owner | state write ownership for claim before send and ACK_OK (LEDGER) | (unassigned) | PENDING |

Both access and storage signatures are a precondition for the gate; the group
log owner co-signs the two group-ledger state-write rows. Filling this sheet
cannot be done by the same executor account. No signature recorded yet.
