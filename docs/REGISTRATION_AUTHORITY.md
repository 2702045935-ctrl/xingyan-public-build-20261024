# 注册状态机

注册账号由独立 Worker 池和 SQLite 账本创建，不再通过主聊天进程重写
`users.json`。

## 状态

```text
received -> hashing -> active
                    \-> failed
```

- `received`：请求已进入注册账本。
- `hashing`：独立 Worker 正在执行密码哈希或手机号建号准备。
- `active`：账户已经原子落盘，可使用同一请求安全重试。
- `failed`：用户名、手机号或其他约束失败；同一请求不会重复建号。

`received -> hashing` 和最终账号写入都在 SQLite 写事务中执行。多个 Worker
同时处理同一请求时，只有一个请求能推进到 `active`。

## 持久化

- 文件：`data/registration-authority.sqlite`
- 模式：WAL、`busy_timeout=15000`
- 账号唯一约束：用户名键、手机号 HMAC
- 请求唯一约束：`requestId` HMAC
- 手机号在 `user_json` 中使用现有 PII AES-256-GCM 格式加密

服务启动时，注册账本中尚未进入 `users.json` 的账号会被恢复到内存用户表。
之后任意一次常规用户保存都会把这些账号自然合并回兼容 JSON。

## Worker

- 默认：`min(4, CPU-1)` 个独立 Worker
- 调整：环境变量 `REGISTRATION_WORKERS=1..8`
- 密码哈希、唯一性检查和 SQLite 写入都在 Worker 中执行
- 聊天主线程只校验验证码、签发登录态和返回用户

注册洪峰不再让聊天消息、上传或页面接口等待密码哈希。

## 独立进程

启动独立注册服务：

```text
DATA_DIR=/opt/xingyan-mainline/data \
REGISTRATION_HOST=127.0.0.1 \
REGISTRATION_PORT=5190 \
REGISTRATION_WORKERS=4 \
REGISTRATION_AUTHORITY_KEY=<本地随机密钥> \
node server/registration-service.js
```

聊天主进程改为远程模式：

```text
REGISTRATION_AUTHORITY_URL=http://127.0.0.1:5190
REGISTRATION_AUTHORITY_KEY=<同一个本地随机密钥>
```

未配置 URL 时继续使用进程内 Worker 池，便于开发和小规模部署。独立服务只监听
`127.0.0.1`，不直接暴露公网；聊天进程和注册服务必须挂载同一个 DATA_DIR。

当前 SQLite 账本适用于单机多 Worker 和独立进程隔离。跨物理机水平扩容仍需把
同一个状态机表迁移到 PostgreSQL 等中心数据库，不能把 SQLite 文件放到多机共享盘。

## 验证

```text
node server/test/registration-authority.test.js
node server/test/registration-service-remote.test.js
node server/test/registration-concurrency.test.js
node server/test/account-registration-sms.test.js
node server/test/phone-registration.test.js
```

状态机测试覆盖：

- 40 个相同请求并发只创建一个账号
- 20 个请求争抢同一用户名，只有一个成功
- 20 个请求争抢同一手机号，只创建一个账号
- Worker 重启后同一请求恢复原账号
- 主服务重启后新注册账号可以正常密码登录
