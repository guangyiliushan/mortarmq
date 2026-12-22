# E2 local gate check — work/rebuild @ 30907b5

Date: 2026-12-21. Environment: Windows 10.0.26300, moon 0.1.20261207 (454d7df),
moonc v1.0.0-rc2+ca74ebe6d.

| command | exit | result |
|---|---:|---|
| moon check --deny-warn --target native | 0 | no work to do |
| moon test --target native | 0 | Total tests: 55, passed: 55, failed: 0 |
| node tools/doc_lint.mjs | 0 | 20 files, 62 links, 0 broken |
| node tools/check_boundaries.mjs | 0 | 49 source files, 0 problems |

This is a local green check on 30907b5, not a gate sign-off.