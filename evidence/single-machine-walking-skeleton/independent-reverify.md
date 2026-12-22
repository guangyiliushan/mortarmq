# E2 independent re-verification entry

Baseline: work/rebuild @ 3da46b3. Run from a clean checkout.

1. moon check --deny-warn --target native
2. moon test --target native   (expect Total tests: 54, passed: 54)
3. For each fresh empty dir: start cmd/brokerlet with 127.0.0.1:PORT DIR config/single-machine.tokens
   (plus optional admin / faults per the scripts), run:
   node tools/single_machine_driver.mjs 127.0.0.1:PORT
   node tools/single_machine_reconcile.mjs DIR
   Expect driver 7/7 PASS and reconcile PASS (records=1, commit.1 gen1 commit_end2 end119).
4. Must-red: node tools/single_machine_red_early_pub.mjs DIR
   (needs brokerlet arg 4 early-pub-ok); node tools/single_machine_red_auto_echo.mjs;
   admin-only (args[5] addr, args[6] admin-only) -> health 200 and driver timeout exit1.
5. Negative: node tools/single_machine_auth_negative.mjs -> CONNECT-BAD, dir unchanged.

Any PASS above is only a candidate until this independent re-run is recorded
and the two component owners sign signoff.md.