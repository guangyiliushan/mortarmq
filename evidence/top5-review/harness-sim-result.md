# harness/sim — revalidation result

Date: 2026-12-21. Verdict: PORT candidate.

- Candidate: test/harness/sim.mbt (new test/harness package)
- Tests: test/harness/sim_test.mbt (4 new tests)
- Old source: archive/legacy-2026-12-18/harness/sim.mbt sha256 b6e926ad4af35a91ab8017bb110ba58659e46357956cda858d7f5252234a674e

## Minimal migration difference

A small deterministic simulation unit: SimEvent{due,seq,kind}, splitmix64-based
schedule(seed), deterministic sort by (due,seq), SimTrace{order,hit,
digest_before,digest_after}, and a swap of the first equal-due pair. The old
SimEnv's FakeClock/FakeNet/FakeDisk dependency is not carried; only the
seed->trace determinism unit is claimed.

## Runs

- first run: moon check --deny-warn --target native exit 0;
  moon test --target native -> Total tests: 21, passed: 21, failed: 0 (4 new).
- second pass from a detached clean worktree: exit 0 / 21-21-0.
- boundary check: 0 problems.
- positive: same seed twice identical trace (order/hit/digest); different
  seed differs; shorter fault gives shorter trace.
- negative (must red): ignore swap_tie -> Total tests: 21, passed: 20, failed: 1 (exit 2).

## Evidence

- test/harness/sim.mbt, test/harness/sim_test.mbt
- evidence/top5-review/harness-sim.md (card)
