# protocol/frame — revalidation result

Date: 2026-12-21. Verdict: PORT candidate.

- Candidate: protocol/frame.mbt (new package protocol/)
- Tests: protocol/frame_test.mbt (5 new boundary tests)
- Old source: archive/legacy-2026-12-18/protocol/frame.mbt sha256 2398abe9c7c8518b0b517b2954d709123bf78a4c5e0850f12e3514396625dc42

## Minimal migration difference

Old decoder: 4-byte BE length || 1-byte op || payload (v0 shape).
New decoder: fixed[10] = length:U32 | op:Byte | flags:Byte | request_id:U32;
length=6+body, range 8..16777216; flags must 0; op 01..1A only.
It returns a BytesView body (no copy), a length-prefixed Need, or a typed
Invalid. No body-field decoding is claimed. No old opcode table, old package,
old disk or old lease import.

## Runs

- first run: moon check --deny-warn --target native exit 0;
  moon test --target native -> Total tests: 9, passed: 9, failed: 0 (5 new).
- second pass from a detached clean worktree: same exit 0 / 9-9-0.
- boundary check: 0 problems; candidate uses only core types.
- positive: length 7 rejected, 8 accepted; max accepted (Need 16777210 on a
  header-only input), max+1 BadLength; every cut Need; concat two frames;
  unknown op; nonzero flags.
- negative (must red): relax length > MAX_LENGTH and accept a one-byte-short input as Full -> Total tests: 9, passed: 7, failed: 2 (exit 2): boundary max test and every-cut test both fail.

## Evidence

- protocol/frame.mbt, protocol/frame_test.mbt
- evidence/top5-review/protocol-frame.md (card)
