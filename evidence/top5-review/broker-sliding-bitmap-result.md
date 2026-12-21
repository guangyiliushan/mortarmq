# broker/sliding_bitmap — revalidation result

Date: 2026-12-21. Verdict: PORT candidate.

- Candidate: group/sliding_bitmap.mbt (new package group/)
- Tests: group/sliding_bitmap_test.mbt (3 new independent-model tests)
- Old source: archive/legacy-2026-12-18/broker/sliding_bitmap.mbt sha256 b17e19095adac7fbcd7b7db2e521211b31a09f132ecdb36f40c316138f1d642b

## Minimal migration difference

Same SlidingBitmap API (new/mark/is_marked/watermark) and the same residue-word bitmap. One mechanical change: SLIDING_WINDOW_BITS 1024 -> 256, because AC-607 says the normal group permits the 256th position and rejects the 257th. The old text only reflects the old code's claim; the new contract wins.
No import of archive, old package, old opcode, old disk or old lease.

## Runs

- first run in worktree: moon check --deny-warn --target native -> exit 0
  moon build --target native -> exit 0
  moon test --target native -> Total tests: 4, passed: 4, failed: 0.
- second pass from a detached clean worktree: same exit 0 / 4-4-0.
- boundary check: 0 problems; the candidate imports only moonbitlang/core.
- positive: out-of-order marks, duplicate mark, 256th accepted / 257th rejected,
  - independent set model; all pass.
- negative (must red): mutate mark() to set floor = seq + 1 (max seen instead
  of contiguous prefix) -> Total tests: 4, passed: 1, failed: 3 (exit 2).

## Evidence

- group/sliding_bitmap.mbt, group/sliding_bitmap_test.mbt
- evidence/top5-review/broker-sliding-bitmap.md (card)
