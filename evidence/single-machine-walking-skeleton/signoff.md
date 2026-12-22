# Single-machine walking skeleton — sign-off sheet

Baseline: work/rebuild @ 0cfe9c5 · contract-subset.md sha256 35b6e7716292c17c47aec4e5a0a2995edc4718f40701e81cc8e665a873eb8d71

| Role | Field | Signer | State |
|---|---|---|---|
| access component owner | interface (input / return / persistence point / rejection semantics), state write ownership, success time point | (unassigned) | PENDING |
| storage component owner | interface (input / return / persistence point / rejection semantics), state write ownership, success time point | (unassigned) | PENDING |
| group log (coordinator) component owner | state write ownership for claim before send and ACK_OK (LEDGER) | (unassigned) | PENDING |

Both access and storage signatures are a precondition for the gate; the group
log owner co-signs the two group-ledger state-write rows. Filling this sheet
cannot be done by the same executor account. No signature recorded yet.
