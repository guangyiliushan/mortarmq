# Top five revalidation ledger

State: OPEN — four of five have a verdict (broker/sliding_bitmap, protocol/frame, delivery/timers, broker/credit_window: PORT candidate); the other one starts at REFERENCE.

A candidate may become PORT only after: one non-empty revalidation, one independent re-run, a clean-tree compile+run of the row's positive and negative cases, and zero dependence on the old tree, old opcodes, old disk, or old lease.

| Object | Card | Old source digest | Old tests |
|---|---|---|---|
| `harness/sim.mbt` | [harness-sim.md](harness-sim.md) | `b6e926ad4af35a91…` | `harness/sim_test.mbt` |
| `protocol/frame.mbt` | [protocol-frame.md](protocol-frame.md) | `2398abe9c7c8518b…` | `protocol/frame_test.mbt`, `protocol/frame_props_test.mbt`, `protocol/frame_props_daily_test.mbt`, `protocol/frame_timeout_test.mbt` |
| `broker/sliding_bitmap.mbt` | [broker-sliding-bitmap.md](broker-sliding-bitmap.md) | `b17e19095adac7fb…` | `broker/sliding_bitmap_test.mbt` |
| `broker/credit_window.mbt` | [broker-credit-window.md](broker-credit-window.md) | `e958ca3e889b3e12…` | `broker/credit_window_test.mbt` |
| `delivery/timers.mbt` | [delivery-timers.md](delivery-timers.md) | `fd5d45f6a7ad866b…` | `delivery/timers_test.mbt`, `delivery/timers_props_test.mbt`, `delivery/timers_props_daily_test.mbt` |

Each card records: locked old source, old tests, the new-contract independent expectation, the must-see red, and the dependencies to cut. Digests are sha256 over archive/legacy-2026-12-18/<path> bytes.
