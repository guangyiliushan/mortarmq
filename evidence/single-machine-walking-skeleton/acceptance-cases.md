# Single-machine walking skeleton — acceptance case matrix

Status: SPEC — live evidence is self-run only (self-run-evidence-index.md); no independent re-run.

| ID | Case | Expected result |
|---|---|---|
| A1 | two independent empty directories, true loopback: CONNECT -> auth -> PUB -> Store -> PULL -> MSG -> ACK | both runs reach ACK; exactly one event id per run |
| A2 | create topic, authorize subscription, configure the dual credit window | SUB succeeds only with the authorized window |
| A3 | PUB receipt time vs store state | PUB_OK only after STORE_COMMIT and STORE_APPLY |
| A4 | claim vs send | CLAIM committed and applied before MSG is sent |
| A5 | ACK receipt time vs group state | ACK_OK only after GROUP_COMMIT and GROUP_APPLY |
| A6 | same event id key/value byte compare | byte-identical |
| A7 | one publish and one confirm success; business metric binding | exactly one each and metric increments by one |
| A8 | force kill after ACK, restart, same group PULL | on-disk records reconcile; same group pull == 0 |
| A9 | auth failure then PUB | acceptance == 0; disk side effects == 0 |
| A10 | ACK only makes credit returnable; a legal CREDIT restores dispatch | no new MSG after ACK until a legal CREDIT; repeated return nets zero |
| A11 | one event id links wire frame, partition record, claim, commit and consumer receipt | all five artifacts carry the same event id |
| R1 | stop business listener but keep admin /healthz | external driver must fail the loop |
| R2 | cut the STORE_APPLY -> PUB_OK link | early success caught by the timing witness |
| R3 | client auto echo / in-process direct call | cannot fill the persistence and network evidence |

Measurements for A3/A4/A5 use the witness ordering: see witness-traces.json and
tools/single_machine_witness.mjs (includes GROUP_APPLY). A1-A2/A6-A11 need the
live executor (not built).
