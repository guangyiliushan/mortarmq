# harness/sim.mbt — revalidation card

- Status: PORT (candidate; see result below)
- Old source: `archive/legacy-2026-12-18/harness/sim.mbt`
- Old source sha256: `b6e926ad4af35a91ab8017bb110ba58659e46357956cda858d7f5252234a674e`
- Old tests: `harness/sim_test.mbt`
- Old surface: SimEnv{clock,net,disk,rng}, SimEnv::new(seed), reproducible(seed, scenario): 同一 seed 两跑结果相等。
- Dependency note: 老 harness 依赖 @ports 等旧包，需断旧依赖后才可 PORT；旧测试只作输入。

## Independent expectation (new contract)

固定种子、时钟起点和故障表，在两个独立进程各跑一次；稳定化的事件顺序、命中切点和终态逐项一致；记录同刻事件选择、kill-at 命中和故障前后摘要。再交换两事件顺序，得到预期的另一条可重放历史。能力档=仿真。

## Must-see red (negative control)

把等时事件改成反向顺序 -> 必须检出轨迹不同；故意移开 kill-at -> 必须因断点未命中被拒。

## Verdict

PORT — candidate test/harness/sim.mbt passes its deterministic-seed tests. See [harness-sim-result.md](harness-sim-result.md).
