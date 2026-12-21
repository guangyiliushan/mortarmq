# Documentation Map

`../docs/` holds the authoritative design set (20 files). This table is navigation only; the named volume is the only source of its rules and this file adds no contract.

| Volume | Owner code area |
|---|---|
| 00-无兼容重制裁定.md / 00-交叉审议终裁.md | charter and review record; no package |
| 01-目标约束与MoonBit1.0基线.md | contract |
| 02-四源能力对照与取舍.md | reference only; no package |
| 03-架构形态与组件边界.md | cmd/brokerlet, cmd/controller, store_api, store_native |
| 04-路由订阅与协议接入.md | protocol, ingress, routing |
| 05-存储与日志.md | partition, native/store |
| 06-投递语义与事务.md | delivery |
| 07-消费组与复制高可用.md | group, replication, native/replica_io |
| 08-流控多租户与元数据.md | flow_control, metadata |
| 09-可观测运维安全与客户端.md | auth, telemetry, admin, client, cmd/ctl |
| 10-质量验证与演进.md | test, test/bench, tools |
| 11-红队审阅与终裁.md | test/fault-injection |
| 12-272K任务切片.md | tools (task records only) |
| 13-总纲.md | cmd/brokerlet, test/e2e |
| 14-决策索引与实验记录.md | tools, evidence |
| 15-子代与评审记录.md | evidence only |
| README.md | entry index |
| 审阅记录/ (2 files) | review record; no package |

Only packages with a first verifiable behaviour are created. The current buildable package is `contract/`.
