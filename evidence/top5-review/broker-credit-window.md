# broker/credit_window.mbt — revalidation card

- Status: PORT (candidate; see result below)
- Old source: `archive/legacy-2026-12-18/broker/credit_window.mbt`
- Old source sha256: `e958ca3e889b3e1289e286278ab854c993cb2b83a5f4d18c297f69a109c66d33`
- Old tests: `broker/credit_window_test.mbt`
- Old surface: CreditWindow/CreditRegistry + CreditMode Set/Add + CreditReport; 旧测试断言过全窗归零（错预期）。
- Dependency note: 旧包 UI 类型名与旧测试语义须以新契约重写；只借双窗算式。

## Independent expectation (new contract)

用当前条数、字节双窗及独立分区台账对照。耗尽任一维停发，ACK 仅累积可归还额度，合法 CREDIT 才补窗；同一归还重试净增为零。关闭分区 0 后，分区 1 仍有 4 条、400 字节 outstanding，共享窗口按现行信用等式逐步对账。

## Must-see red (negative control)

旧断言的全窗归零、全量退还及 ACK 即可发三种行为均须被拒，报告差的是分区责任、条数还是字节。

## Verdict

PORT — candidate flow_control/credit_window.mbt passes its dual-window tests. See [broker-credit-window-result.md](broker-credit-window-result.md).
