# Single-machine walking skeleton — gate open

Date: 2026-12-21. State: OPEN — the five revalidation verdicts are done; no
single-machine round-trip implementation exists yet.

## Gate (from the roadmap)

Goal: from an empty directory start a real client, business ingress and native
Store. One authorized principal, one topic, one partition, one reliable group
proves business traffic enters the listening port through real dispatch,
persistence, delivery and settlement.

Must deliver: executable single-machine acceptance pack — build/run entry,
minimal config, external driver, positive and rejected traces, and a business
metric binding. Proxy and Store use the current six-operation boundary and
enable only the operations needed for the loop. The script links wire frame,
partition record, claim, commit and consumer receipt by one unique event id.

Exit gate:
- two independent directories over true loopback:
  CONNECT -> auth -> PUB -> Store -> PULL -> MSG -> ACK
- topic created, subscription authorized, double window configured
- PUB is returned only after persistent commit and apply
- claim happens before send; ACK is returned only after group state is
  persistently committed
- same event id's key and value are byte-identical
- exactly one publish and one confirm succeed; business metric has the
  corresponding increment
- after confirm, force kill and restart: on-disk records reconcile; the same
  group pulls zero
- auth failure then PUB: acceptance and disk side effects are zero

Must-be-red controls:
- stop the business listener but keep the admin health endpoint -> external
  driver must fail the loop
- disconnect the storage-commit -> PUB-receipt constraint so a test build
  returns success early -> timing witness must catch it
- client auto-echo and in-process direct call cannot fill the persistence and
  network evidence

Precondition still open: the access and storage component owners sign the
interface, state write ownership, and success time point for this gate.

## First work items

1. [DONE] Six-operation contract subset needed by the loop: append / read_range / stat / lease — see ../../store_api/contract-subset.md.
2. [PARTIAL] Minimal config and process entry for one brokerlet (business listener) plus one native Store: config/single-machine.json and cmd/{brokerlet,controller,ctl} skeletons exist; listener and store are NOT wired.
3. External driver: CONNECT -> auth -> PUB -> PULL -> ACK on loopback; unique
   event id; measure the ordering witness (claim before send; ACK after group
   commit).
4. Restart proof: kill after ACK, reopen from disk, same group pull = 0.
5. Auth-failure negative: no acceptance, no disk write.
6. Red controls from the gate list.

Status of each: NOT STARTED.

## Ordering witness model (not an exit-gate run)

`witness-traces.json` + `tools/single_machine_witness.mjs` encode the required order:
CONNECT -> AUTH -> PUB -> STORE_COMMIT -> STORE_APPLY -> PUB_OK -> PULL -> CLAIM -> MSG -> ACK -> GROUP_COMMIT -> ACK_OK -> KILL_RESTART -> REPULL_EMPTY.
The good trace passes; early_pub_ok, ack_before_group_commit and send_before_claim are rejected.
This is a model only: no live loopback driver exists yet.

## Loopback listener smoke (partial)

A real loopback listener skeleton is wired in cmd/brokerlet (moonbitlang/async 0.22.11); one Node net.connect got the fixed banner. See loopback-smoke.md. This is NOT the gate: no protocol handler, no Store.
