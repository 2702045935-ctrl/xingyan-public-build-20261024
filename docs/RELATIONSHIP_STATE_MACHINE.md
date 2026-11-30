# 好友与拉黑状态机

## 权威数据

`data/relationship-state.sqlite`

- `relationship_edges`：按 `owner_id -> peer_id` 保存单向好友和拉黑状态。
- `relationship_requests`：保存新的朋友申请生命周期。
- `relationship_operations`：按 `actor_id + operation_id` 保证重试幂等。
- `relationship_outbox`：保存可游标同步的关系变更。

## 好友方向

```text
none / pending / friend / deleted
```

- 删除 A→B 只改变 A 对 B，不改变 B 对 A。
- 被删除方不会立即收到删除通知。
- 被删除方发送消息时，服务端检查接收方方向并拦截。
- 重新添加创建新的 `pending` 申请，不直接恢复 `friend`。

## 拉黑方向

```text
normal / blocked
```

- 拉黑不改变好友状态。
- 删除好友不解除拉黑。
- 解除拉黑不恢复好友。
- 消息、朋友圈、通话和添加好友统一查询拉黑状态。

## 新的朋友

```text
pending -> accepted
        -> rejected
        -> withdrawn
        -> expired
```

通讯录接口直接读取申请状态机，不再依赖共享好友行当前是
`pending` 还是 `accepted`。

## 多设备同步

```text
GET /api/relationships/sync?since=<cursor>
```

客户端按 `friendVersion` 和 `blockVersion` 单调应用，低版本事件丢弃。
断线重连后从每账号独立游标补拉。

## 分片复制

- 每次状态迁移在同一个 SQLite 事务中写入 `relationship_outbox`。
- 后台按批读取未投递记录，通过带分片密钥的
  `/__shard/relationship-replicate` 投递。
- 接收端按 `friendVersion`、`blockVersion` 做 LWW，旧版本直接丢弃。
- 只有全部目标分片确认后才标记 `delivered_at`；失败保留并重试。
- 复制应用不会再产生新的 outbox，避免循环广播。
