# delivery/timers — revalidation result

Date: 2026-12-21. Verdict: PORT candidate.

- Candidate: delivery/timers.mbt (new package delivery/)
- Tests: delivery/timers_test.mbt (4 new tests)
- Old source: archive/legacy-2026-12-18/delivery/timers.mbt sha256 fd5d45f6a7ad866bbde9697774ae3e2f97d47c83cd9417917c2480aba98858d1

## Minimal migration difference

The old in-memory RetryTimers min-heap is kept as the timing-wheel wake-up
signal only. The new TimerHeap is a pure ordered heap over
{due_ms, task_id, generation} with schedule/cancel/next_due/due/rebuild and
a generation validity predicate. The old DeliveryKey and its group/topic/
partition fields are dropped; the new contract says the heap is only a
wake-up signal and the Store's conditional command decides visibility.

## Runs

- first run: moon check --deny-warn --target native exit 0;
  moon test --target native -> Total tests: 13, passed: 13, failed: 0 (4 new).
- second pass from a detached clean worktree: same exit 0 / 13-13-0.
- boundary check: 0 problems; candidate uses only core types.
- positive: same-tick deterministic order; inclusive due boundary and before
  not due; empty returns []; duplicate cancel false; re-register after
  cancel; rebuild from persistent due index; stale generation filtered.
- negative (must red): turn due<=now into due<now -> Total tests: 13, passed: 9, failed: 4 (exit 2): boundary, same-tick, rebuild, and generation tests catch it.

## Evidence

- delivery/timers.mbt, delivery/timers_test.mbt
- evidence/top5-review/delivery-timers.md (card)
