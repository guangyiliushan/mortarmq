# delivery/timers.mbt — revalidation card

- Status: PORT (candidate; see result below)
- Old source: `archive/legacy-2026-12-18/delivery/timers.mbt`
- Old source sha256: `fd5d45f6a7ad866bbde9697774ae3e2f97d47c83cd9417917c2480aba98858d1`
- Old tests: `delivery/timers_test.mbt`, `delivery/timers_props_test.mbt`, `delivery/timers_props_daily_test.mbt`
- Old surface: RetryTimers::new/schedule/cancel/next_due_tick/due; in-memory min-heap keyed (due_tick_ms,topic,partition,group,sequence).
- Dependency note: 旧堆只作唤醒信号候选；业务可见性归 §06 的 Store 条件命令，不属本件。

## Independent expectation (new contract)

固定虚拟时钟，覆盖同刻、恰好到点、未到点、重复取消、重新登记与从持久到期索引重建。逐次对照到期项集合，失效代次不唤醒有效任务，同一有效标识不漏唤醒，空堆不产出。堆输出是唤醒信号，业务可见性由现行 Store 条件命令验证。

## Must-see red (negative control)

提前一刻弹出、取消后仍按旧代次唤醒，或把时钟跳变直接当作可见提交 -> 定时或集成断言须准确判红。

## Verdict

PORT — candidate delivery/timers.mbt passes its virtual-clock and rebuild tests. See [delivery-timers-result.md](delivery-timers-result.md).
