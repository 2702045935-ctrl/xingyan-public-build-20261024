# 星言永续运行时

“永续运行时”不是物理永动机。它仍需要 CPU、内存、磁盘和网络能量，
目标是在有界资源内持续运行、自动恢复、空闲回收，并避免长期使用后逐渐
变慢或堆积。

## 第一版保证

- 事件驱动：没有任务时只保留必要的单个唤醒定时器，不做常驻轮询。
- 有界队列：达到 `maxQueue` 后明确返回 `QUEUE_FULL`，不继续吞掉请求。
- 有界并发：最多运行 `maxConcurrency` 个处理器。
- 持久入队：生产路径使用 `databaseFile`，SQLite `WAL + synchronous=FULL`；
  旧 `stateFile` JSON 检查点仍兼容并可自动迁移。
- 崩溃续跑：进程重启后会重新装载未完成任务。
- 有界重试：失败任务指数退避，达到 `maxAttempts` 后进入死信。
- 内存冷却：RSS 达到 `maxRssMb` 后暂停派发，冷却后重新检查。
- 空闲回收：队列和运行任务都为空时触发一次 `onIdle` 回收钩子。
- 单唤醒调度：重试和延迟任务只安排下一次最早唤醒，不进行忙等。
- 完成后去重：SQLite WAL 保留有上限的完成事件账本，重复事件不会再次执行。
- 存储有界：完成账本超过上限会裁剪；WAL 可显式 `TRUNCATE` 检查点。
- 磁盘写满：持久入队失败会从内存回滚，不会被当成已接受任务继续执行。

## 一致性边界

当前是**有界至少一次**语义，不是跨崩溃精确一次。处理器效果提交后、检查点
更新前发生崩溃时，任务可能再次执行。因此接入消息、朋友圈、好友状态和支付
时必须使用幂等键。支付仍应走现有强一致账本，不使用该原型替代支付事务。

## 当前状态

内核位于 `server/lib/perpetual-runtime.js`，SQLite WAL 迁移和恢复测试已通过，
Outbox 适配层位于 `server/lib/perpetual-outbox.js`。

消息提交后统计和搜索索引已通过 `PERPETUAL_MESSAGE_OUTBOX_ENABLED=1`
默认关闭地接入主链路。它异步记录日期、消息类型、会话类型和计数，并生成
HMAC 搜索 token；搜索库不保存消息正文，也不参与消息成功判定。
健康接口 `/api/health` 的 `messageOutbox` 字段可查看队列、重试和死信状态。

同一 1,000 条、1,000 并发测试中，开启 Outbox 后 QPS 从 `482.7`
变为 `467.7`，P99 从 `2016.9ms` 变为 `2080.3ms`，RSS 增加约 `11MB`。
10,000 条测试中消息、落库、Outbox 和搜索索引消息数均为 10,000，
索引 token 为 25,580，队列与死信最终为 0。

推送队列可通过 `PERPETUAL_PUSH_OUTBOX_ENABLED=1` 切入持久 Outbox。
标题和正文使用 AES-256-GCM 加密后再写 SQLite WAL；发送时解密并调用原
`pushToUser`。10,000 条模拟传输达到 3,394 pushes/s，加密、重试、去重和
collapse 测试通过。真实 APNs 凭据与真机送达仍是独立验收项。

朋友圈发布可通过 `PERPETUAL_MOMENT_OUTBOX_ENABLED=1` 使用持久扇出。
事件只保存动态 ID、作者和时间，不复制动态正文。10,000 条发布测试中，
HTTP、落盘和 Outbox 完成数均为 10,000，最终积压与死信为 0。

5,000 个任务跑完后，完成账本只保留 500 条，队列为 0，主库约 240KB，
检查点后的 WAL 为 0。SQLite 写满测试中前 15 条已确认任务在恢复容量后
全部重新执行，失败提交没有产生幽灵任务。

三路综合长稳使用：

```bash
node server/tools/perpetual-outbox-soak.js \
  --seconds=86400 \
  --messages-per-second=20 \
  --moments-per-second=5 \
  --pushes-per-second=10 \
  --sample-seconds=300 \
  --report=diagnostics/perpetual-outbox-soak-24h.json
```

60 秒烟测完成 5,460 条消息、1,092 条朋友圈和 2,730 条推送；
消息搜索索引、朋友圈广播和推送传输数量全部一致，最终积压和死信为 0。
24 小时正式长稳尚未执行，不能用烟测替代。
接入顺序建议：

1. 继续做 WAL/搜索 token 增长和磁盘写满测试。
2. 配置真实 APNs 凭据，做真机送达、collapse 和无效 token 清理验收。
3. 做真实双 Cell 朋友圈接收端送达和未读一致性验收。
4. 朋友圈扇出加入低优先级冷却和跨 Cell 复制。
5. Cell 间复制事件，与现有 lease/fencing 合并。
6. 完成重复投递和磁盘写满测试。
7. 通过生产隔离 Cell 长稳后再进入正式写路径。
