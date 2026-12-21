# Reset and isolation review

2026-12-21. Second-pass verification of the reset exit gate, run from a clean detached worktree (archive moved out) and from the archive index.

| Check | Evidence | Result |
|---|---|---|
| Tag points at the pre-move commit | `git rev-parse archive/legacy-2026-12-18^{commit}` = 84f050685407edb3a1f28a0af48e49ca07748e5b | PASS |
| Snapshot tree hash matches the index | `git rev-parse 04dc9af:archive/legacy-2026-12-18` = da6337a33b5a42df1fd25800df11cbc6239d30fc | PASS |
| Snapshot is the pre-move tree | name sets 357 = 357, 0 diff; blob hashes equal (git ls-tree) | PASS |
| Baselines are present with digests | evidence/baselines/manifest.json: 9 files, sha256 all match | PASS |
| Baseline claims match the logs | legacy-check-native.txt: 3 errors / 264 warnings; after async@0.22.11 native 924 total / 923 pass / 1 fail; js 782/781/1; wasm 917/916/1 | PASS |
| Toolchain | moon 0.1.20261207 (454d7df); moonc v1.0.0-rc2+ca74ebe6d; moonrun 0.1.20261207 | PASS |
| No-old-tree checkout | detached worktree with archive moved out: moon check --deny-warn --target native, moon build --target native, moon test --target native all exit 0; 1 test passed | PASS |
| doc-lint | 20 files, 62 relative links checked, 0 broken | PASS |
| boundary | 2 source files, 0 problems | PASS |
| Negative controls | old-tree reference -> boundary exit 1; broken link -> doc-lint exit 1 | PASS |

Verdict: reset exit gate PASS.
