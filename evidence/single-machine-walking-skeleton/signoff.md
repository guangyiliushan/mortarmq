# Single-machine walking skeleton — sign-off sheet

Baseline: work/rebuild @ 0cfe9c5 · contract-subset.md sha256 35b6e7716292c17c47aec4e5a0a2995edc4718f40701e81cc8e665a873eb8d71

| Role | Field | Signer | State |
|---|---|---|---|
| access component owner | interface (input / return / persistence point / rejection semantics), state write ownership, success time point | user-designated independent subagent Meridian (gpt-6.2-sol; agent 01a29c2b-f33b-7360-9add-33d5440c83ee) · 2026-12-22 · work/rebuild @ 0cfe9c5 · sha256 35b6e7716292c17c47aec4e5a0a2995edc4718f40701e81cc8e665a873eb8d71 | SIGNED |
| storage component owner | interface (input / return / persistence point / rejection semantics), state write ownership, success time point | user-designated independent subagent Hypatia (gpt-6.2-sol; agent 01a29c2b-fd62-74d2-9836-673a4a1998f0) · 2026-12-22 · work/rebuild @ 0cfe9c5 · sha256 35b6e7716292c17c47aec4e5a0a2995edc4718f40701e81cc8e665a873eb8d71 | SIGNED |
| group log (coordinator) component owner | state write ownership for claim before send and ACK_OK (LEDGER) | user-designated independent subagent Mencius (gpt-6.2-sol; agent 01a29c2c-06d3-7e03-8456-7674d0c08147) · 2026-12-22 · work/rebuild @ 0cfe9c5 · sha256 35b6e7716292c17c47aec4e5a0a2995edc4718f40701e81cc8e665a873eb8d71 | SIGNED |

Both access and storage signatures are a precondition for the gate; the group
log owner co-signs the two group-ledger state-write rows. Filling this sheet
cannot be done by the same executor account. Signatures recorded 2026-12-22 (user-designated independent subagents; see signoff-2026-12-22.md).
