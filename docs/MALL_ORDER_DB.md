# 商城库存与订单事务

商城浏览继续使用 `mall.json` 快照、ETag 和 gzip。库存与订单使用独立 SQLite：

```text
DATA_DIR/mall.sqlite
```

可通过 `MALL_DATABASE_FILE` 指向共享磁盘上的固定数据库文件。

## 保证

- `BEGIN IMMEDIATE` 原子检查并扣减库存。
- 订单与库存扣除在同一事务提交。
- 同一订单号重复提交不会再次扣库存。
- 取消订单和库存回补在同一事务完成。
- 重复取消不会重复回库。
- 410、BadDeviceToken 等推送失效 token 与商城订单无关。
- 旧 `mall-admin.json` 订单首次读取时自动补入 SQLite。
- `/api/health` 的 `mall.inventory` 返回订单数、GMV、待发货和发货中数量。

## 多进程要求

所有商城服务进程必须指向同一个 `MALL_DATABASE_FILE`。SQLite 已启用：

```text
journal_mode = WAL
synchronous = FULL
busy_timeout = 10000
```

这不是把 JSON 文件简单换名，超卖判断、库存扣减、订单落库和回滚都在同一个
数据库事务内完成。

## 验收

```text
node server/test/mall-inventory-db.test.js
node server/test/mall-order-db.test.js
node server/test/mall-catalog-cache.test.js
node server/test/mall-admin.test.js
node server/test/payment-database-concurrency.test.js
```

扩大争抢测试：

```text
MALL_DB_WORKERS=16 MALL_DB_ATTEMPTS=500 MALL_DB_STOCK=4000 \
  node server/test/mall-inventory-db.test.js
```

本机隔离结果：8,000 次跨进程事务争抢 4,000 件库存，耗时约 2.5 秒，
4,000 单成功、4,000 单库存不足，库存最终为零且没有负数。

HTTP 下单争抢：

```text
MALL_ORDER_USERS=200 MALL_ORDER_STOCK=100 \
  node server/test/mall-order-db.test.js
```

本机隔离结果：200 个不同账号同时下单 100 件库存，约 0.9 秒完成，
100 单成功、100 单返回库存不足，取消其中一单后库存原子回补为 1。
