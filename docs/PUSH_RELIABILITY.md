# 离线推送可靠性

离线推送使用 APNs HTTP/2。当前生产默认：

- 每个环境最多 2 条复用连接。
- 全局最多 128 个进行中的 APNs stream。
- 单用户并发分发上限 64。
- 429、5xx 和网络错误最多 3 次尝试，使用指数退避、抖动和 `Retry-After`。
- `410`、`BadDeviceToken`、`Unregistered`、`DeviceTokenNotForTopic` 会删除失效 token。
- 普通 `400`（例如 payload 错误）不会误删设备 token。
- 同一用户的同一会话待发通知会合并为最新一条。
- 推送用户队列默认最多 50,000 项，避免无界内存增长。

`/api/health` 的 `push` 字段包含：

- 当前 APNs 连接数、stream 水位和队列长度。
- 请求、接受、重试、瞬时错误、超时和网络错误计数。
- 失效 token 清理数、最近错误和连接池配置。
- 推送用户队列的合并、丢弃和完成计数。

## 配置

```text
APNS_CONNECTION_COUNT
APNS_MAX_IN_FLIGHT
APNS_MAX_ATTEMPTS
APNS_REQUEST_TIMEOUT_MS
PUSH_USER_CONCURRENCY
PUSH_QUEUE_MAX
```

## 验证

```text
node server/test/push-burst.test.js
node server/test/device-sync-state.test.js
node server/test/message-outbox-reconnect.test.js
node server/test/shard-event-outbox.test.js
```

`push-burst` 使用隔离 fake APNs，覆盖 10,000 个目标、429/500 重试、
失效 token、非 token 400、连接池和健康指标。真实 Apple APNs 到达率仍需生产密钥
和真机后台推送验收。

扩大目标数：

```text
PUSH_BURST_TARGETS=30000 node server/test/push-burst.test.js
```
