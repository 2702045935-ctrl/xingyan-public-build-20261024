# 运行时资源熔断

服务端在流量限流之外增加资源水位保护。它不修改聊天滚动、生活圈预取或上传链路，
只决定过载时哪些新请求继续进入业务层。

## 状态

| 状态 | 行为 |
|---|---|
| `normal` | 保持现有功能，不额外拦截 |
| `guarded` | 暂停朋友圈发布、搜索、上传、AI、商城、视频等高开销接口；聊天、支付、健康检查继续；WebSocket 仍受现有连接限额保护 |
| `open` | 仅健康检查和版本接口继续；其他 API 与新 WebSocket 返回 503；已有 WebSocket 保留并继续接收消息 |

状态变化使用连续采样和滞回恢复，不会因单次尖峰立即熔断，也不会在压力刚下降时
马上全量放开。当前状态、原因、采样值和阈值都写入 `/api/health` 的
`resourceCircuit` 字段。

## 默认阈值

| 指标 | 降载 | 熔断 |
|---|---:|---:|
| 事件循环利用率 | 95% | 仅预警，不单独全熔断 |
| 事件循环延迟 P99 | 250ms | 750ms |
| 进程 RSS | 系统内存约 55%，最多 3GB | 系统内存约 75%，最多 4.5GB |
| 单核 load1 | 2.0 | 4.0 |

事件循环连续 3 次达到降载水位后进入 `guarded`；连续 2 次达到熔断水位后进入
`open`。连续 12 次低于水位才恢复，并且从 `open` 先退到 `guarded`，再退到
`normal`。

## 线上回滚

紧急关闭资源熔断：

```text
RESOURCE_BREAKER_ENABLED=0
```

调整阈值时可使用：

```text
RESOURCE_BREAKER_SAMPLE_MS
RESOURCE_BREAKER_WARMUP_MS
RESOURCE_BREAKER_ENTER_GUARDED_SAMPLES
RESOURCE_BREAKER_ENTER_OPEN_SAMPLES
RESOURCE_BREAKER_RECOVER_SAMPLES
RESOURCE_BREAKER_GUARD_ELU
RESOURCE_BREAKER_GUARD_LAG_P99_MS
RESOURCE_BREAKER_OPEN_LAG_P99_MS
RESOURCE_BREAKER_GUARD_RSS_MB
RESOURCE_BREAKER_OPEN_RSS_MB
RESOURCE_BREAKER_GUARD_LOAD_PER_CORE
RESOURCE_BREAKER_OPEN_LOAD_PER_CORE
```

## 验收

```text
node server/test/runtime-pressure.test.js
node server/test/production-circuit-breaker.test.js
node server/tools/chat-capacity-load.js \
  --stages=1000 --rounds=2 --connection-batch=100 \
  --production-limits=1 --reconnect=0
```
