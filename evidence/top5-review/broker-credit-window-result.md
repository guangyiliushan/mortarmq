# broker/credit_window — revalidation result

Date: 2026-12-21. Verdict: PORT candidate.

- Candidate: flow_control/credit_window.mbt (new package flow_control/)
- Tests: flow_control/credit_window_test.mbt (4 new tests)
- Old source: archive/legacy-2026-12-18/broker/credit_window.mbt sha256 e958ca3e889b3e1289e286278ab854c993cb2b83a5f4d18c297f69a109c66d33

## Minimal migration difference

Rebuilt only the dual-dimension arithmetic: G = F + P + U + R with
outstanding = P + U + R, reserve, settle (U -> R only), credit_add (R -> F
only), credit_set (G' = outstanding + F), release_partition. The old wrong
assertions (whole-window zero, full return, ACK-implies-send) are rejected
by the new tests. The full old 20K CreditWindow/CreditRegistry surface is not
claimed; this is the minimal unit only. No old import.

## Runs

- first run: moon check --deny-warn --target native exit 0;
  moon test --target native -> Total tests: 17, passed: 17, failed: 0 (4 new).
- second pass from a detached clean worktree: exit 0 / 17-17-0.
- boundary check: 0 problems; candidate uses only core types.
- positive: dual window stops at the smaller dimension; ACK only makes
  returnable and credit_add restores free; repeated return has zero net gain;
  close partition 0 leaves partition 1 4 count / 400 bytes outstanding.
- negative (must red): make settle also add free (ACK-implies-send) -> Total tests: 17, passed: 15, failed: 2 (exit 2).

## Evidence

- flow_control/credit_window.mbt, flow_control/credit_window_test.mbt
- evidence/top5-review/broker-credit-window.md (card)
