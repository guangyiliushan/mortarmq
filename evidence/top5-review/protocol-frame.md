# protocol/frame.mbt — revalidation card

- Status: PORT (candidate; see result below)
- Old source: `archive/legacy-2026-12-18/protocol/frame.mbt`
- Old source sha256: `2398abe9c7c8518b0b517b2954d709123bf78a4c5e0850f12e3514396625dc42`
- Old tests: `protocol/frame_test.mbt`, `protocol/frame_props_test.mbt`, `protocol/frame_props_daily_test.mbt`, `protocol/frame_timeout_test.mbt`
- Old surface: 旧 decode_frame: 4 字节 BE length || 1 字节 op || payload（v0），旧 Op 表 15 个；新线协议是 fixed[10]=length:U32|op:U8|flags:U8|request_id:U32，length=6+body，8..16777216，flags=0，body=meta_len:uvar32|meta|value_len:uvar32|value，meta<=65536，value<=1048480，整批<=1 MiB。
- Dependency note: 旧 15-op 表/旧操作码全部 DROP；只可借帧边界判定算法。

## Independent expectation (new contract)

只载入新协议边界和登记操作。把合法帧逐切点拆分、把两帧拼接，逐项核对消费字节、完整帧数和剩余输入；半帧无分发。输入恰好上限、上限加一、坏长度、未登记旧操作码和跨边界截断；各例结果符合当前契约，拒绝项业务副作用与未经校验的正文分配均为零。

## Must-see red (negative control)

改为认可越限长度、半帧先分发，或启用旧操作码表 -> 对应边界、分发、零副作用断言各自失败。

## Verdict

PORT — candidate protocol/frame.mbt passes its boundary tests. See [protocol-frame-result.md](protocol-frame-result.md).
