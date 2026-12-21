# Archive index

`legacy-2026-12-18/` is the read-only snapshot of the previous implementation tree. It is not a build input: never import it from the implementation root.

| Field | Value |
|---|---|
| Original commit | 84f050685407edb3a1f28a0af48e49ca07748e5b |
| Protection tag | archive/legacy-2026-12-18 |
| Snapshot tree | da6337a33b5a42df1fd25800df11cbc6239d30fc |
| Moved files | 353 (100% renames) |
| Root copies kept | .gitattributes, .gitignore, LICENSE, NOTICE |

## Frozen baselines

Raw logs: `../experiments/2026-12-18-moonbit10-probe/legacy-*.txt`; local copies and digest manifest: `../evidence/baselines/manifest.json`.

- original (moonbitlang/async@0.20.2): `moon check --target native` exit 1, 3 errors (all in async 0.20.2), 264 warnings. Log: legacy-check-native.txt (sha256 449d633944aeaab6a20caa2fa5148d7eb6747053824a47d8abbd9808367f7e17).
- dependency-only upgrade (moonbitlang/async@0.22.11): `moon check --target all` 0 errors, 320 warnings; `moon test --target native` 924 total / 923 passed / 1 failed; js 782/781/1; wasm 917/916/1; wasm-gc compile fail; `moon bench --target native` 4/4. Logs: legacy-check-all-after-async.txt, legacy-test-native-after-async.txt, legacy-test-js-after-async.txt, legacy-test-all-after-async.txt, legacy-test-wasmgc-after-async.txt, legacy-bench-native-after-async.txt.
- seeds and fault notes: `legacy-2026-12-18/test/m1/regression/seeds.md`, `legacy-2026-12-18/test/m1/regression/fault-matrix.md`.
- audit: `../research/2026-12-19_old-code-experiments-audit/README.md`, `../research/2026-12-19_old-code-experiments-audit/EVIDENCE.md`.
- toolchain: moon 0.1.20261207 (454d7df 2026-12-07), moonc v1.0.0-rc2+ca74ebe6d (2026-12-04), moonrun 0.1.20261207.

## Revalidation entry

`git worktree add <dir> archive/legacy-2026-12-18` checks out the pre-move tree from the protection tag. Re-run the original baseline there with the recorded toolchain; do not edit the snapshot.
