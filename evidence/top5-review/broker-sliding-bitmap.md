# broker/sliding_bitmap.mbt — revalidation card

- Status: PORT (candidate; see result below)
- Old source: `archive/legacy-2026-12-18/broker/sliding_bitmap.mbt`
- Old source sha256: `b17e19095adac7fbcd7b7db2e521211b31a09f132ecdb36f40c316138f1d642b`
- Old tests: `broker/sliding_bitmap_test.mbt`
- Old surface: SlidingBitmap::new(watermark), mark(seq)->Bool, is_marked(seq)->Bool, watermark()->UInt64, snapshot()->Array[UInt64]；1024-bit window (16 words)。
- Dependency note: 只借连续性算法；旧的单一 ack_floor 用法不能直接当双前缀。

## Independent expectation (new contract)

以独立集合模型对照乱序、重复、前窗及边界，首洞未填之前只增稀疏集合。普通组核对第 256 与第 257 位的边界，移动和重放后逐项比连续前缀与洞。集成夹具用两份状态映射核对成功、结清两个前缀，位图本体只承诺其连续性算法。

## Must-see red (negative control)

把前缀设成已见最大号：先确认 43 后确认 41，模型必须报首洞被跨越；重复置位不得导致窗口额外移动。

## Verdict

PORT — candidate port group/sliding_bitmap.mbt passes its independent model tests. See [broker-sliding-bitmap-result.md](broker-sliding-bitmap-result.md).
