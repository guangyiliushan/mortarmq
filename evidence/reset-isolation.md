# Reset and isolation evidence

Date: 2026-12-21. Repository: mortarmq/mortarmq. Branch: work/rebuild.

## Reset record

| Item | Value |
|---|---|
| Pre-reset HEAD | 84f050685407edb3a1f28a0af48e49ca07748e5b |
| main before | 724a861 (fast-forwarded to 84f0506) |
| Tag | archive/legacy-2026-12-18 -> 84f0506 |
| Archive move commit | 04dc9afde64bb36c04e208d6e5b1e87e6781966f |
| Archive snapshot tree | da6337a33b5a42df1fd25800df11cbc6239d30fc |
| Archive files | 353 renames (100%) + 4 root copies |
| New build root | repository root: moon.mod + contract/ |

## Checks after reset (this worktree)

| Command | Result |
|---|---|
| `moon check --deny-warn --target native` | exit 0 (3 tasks) |
| `moon build --target native` | exit 0 |
| `moon test --target native` | 1 total, 1 passed, 0 failed |
| `node tools/doc_lint.mjs` | 20 files, 62 relative links checked, 0 broken (79 raw links; 17 anchors skipped) |
| `node tools/check_boundaries.mjs` | 2 source files, 0 problems |

## Negative controls (must be rejected)

- Add an old-tree reference to a source file in a temp copy -> `node tools/check_boundaries.mjs` exits 1 with "forbidden build-path reference".
- Add a broken link to a docs copy -> `node tools/doc_lint.mjs` exits 1 with "doc-lint: broken".
- Keep a top-level old package directory (e.g. broker) -> `node tools/check_boundaries.mjs` exits 1.

## Frozen inputs

See [archive/README.md](../archive/README.md): original commit, snapshot tree, two baselines, toolchain, logs, seeds, revalidation entry.


## Clean checkout check

Detached worktree at this commit, with the archive directory moved out of the tree:

- `moon check --deny-warn --target native` -> exit 0 (3 tasks)
- `moon build --target native` -> exit 0
- `moon test --target native` -> 1 total, 1 passed, 0 failed
- `node tools/doc_lint.mjs` -> 20 files, 62 links, 0 broken

## Exit gate ledger (current)

- [x] no-old-tree checkout: moon check / build / test --target native exit 0; 1 smoke test ran
- [x] production import and CI edges to the old tree: 0 (tools/check_boundaries.mjs)
- [x] doc-lint: 20 files, 62 relative links checked, 0 broken
- [x] old-tree reference negative control: boundary check exits 1
- [x] broken doc-link negative control: doc-lint exits 1
- [x] second-pass verification recorded: evidence/reset-isolation-review.md
