# 通讯录 10 万人压力记录

- 时间：2026-12-01 17:50 Asia/Shanghai
- 被测安装包：`b2612011058`
- 代码基线：`codex/b2612011058-sticker-search-fix`
- 真机 UDID：`00008150-00191CC40C42401C`
- App 进程：`80183`
- 结论：基础功能通过，待后续优化。

## 压力配置

```text
XINGYAN_STRESS_PROFILE=group-2000000-members-10000
XINGYAN_STRESS_GROUPS=2000
XINGYAN_STRESS_MEMBERS=10000
XINGYAN_STRESS_AUTO_OPEN=0
XINGYAN_CONTACT_STRESS=100000
```

通讯录压力与 2,000 个万人群会话压力同时运行，没有关闭或替换会话压力夹。

## 实测结果

- 通讯录成功加载 100,000 条，最后可见记录为“周联系人99986”。
- 联系人索引正常生成，顶部“通讯录”和“添加”入口正常。
- 初始化阶段 App CPU 约为 `36%–62%`。
- 初始化完成后空闲 CPU 为 `0.02%–0.13%`，偶发瞬时峰值为 `14.72%`。
- 空闲整机 CPU 约为 `60%–62%`。
- App 物理占用约为 `2.20 GB`。
- App 压缩内存约为 `176 MB`。
- 系统换页约为 `554 MB`。
- 线程数稳定为 `7`。
- 仅会话压力时 App 物理占用约为 `908 MB`，加入 100,000 通讯录后增量约为 `1.29 GB`。

## 待优化

1. 降低 100,000 通讯录首次目录构建的 CPU 峰值。
2. 降低通讯录页面的常驻内存，重点检查目录快照、索引和头像解码缓存。
3. 保持完整联系人索引、搜索、左滑和现有排版不变。
4. 不得修改聊天、会话预取、生活圈、上传和网络链路。
5. 后续复测必须同时保留 2,000 个万人群会话压力，确认互不影响。

## 原始截图

- `diagnostics/contacts-100000-combined.png`

## 700,000 生活圈追加测试

- 50,000 条预加载成功，App 未闪退；物理占用约 `1.78 GB`。
- 50,000 条连续滚动最低 `43 FPS`，平均 `54.1 FPS`，已经低于 45 FPS 门禁。
- 700,000 条全量预加载后进入生活圈，原进程 `80346` 被系统终止。
- 系统自动拉起新进程 `80385`，新进程初始占用约 `52 MB`。
- 崩溃类型不是普通 Swift 异常，也不是 Jetsam 内存终止，而是主线程看门狗：
  - `EXC_CRASH (SIGKILL)`
  - `Termination: FRONTBOARD`
  - 原因码 `2343432205`（`0x8BADF00D`）
- 崩溃主线程停在：
  - `ISO8601DateFormatter dateFromString`
  - `NativeMomentFeed.Coordinator.applyIfNeeded`
  - `PlatformViewControllerRepresentableAdaptor.updateViewProvider`
- 分析：生活圈进入时在主线程遍历全部 700,000 条数据；每条都计算日期分组标题，并触发 ISO8601 时间解析和完整可 diff 数据源构建，最终超过前台看门狗时限。
- 崩溃文件：`diagnostics/device-crashes/CHRIS-2026-12-01-180126.ips`

### 700,000 优化方向

1. 日期解析和日期分组移到后台线程，不在主线程逐条调用 `ISO8601DateFormatter`。
2. 首屏只生成可见窗口的数据源，不能一次性物化 700,000 个 `NativeMomentFeedItem`。
3. 分页继续按当前预取逻辑消费，禁止进入页面时全量扫描。
4. 保留现有原生 cell、排版、滚动预取和生活圈视觉，不改聊天与通讯录。

### 第一版优化记录

- `NativeMomentFeed` 增加 20,000 行阈值。
- 超过阈值时切换为虚拟 `UITableViewDataSource`。
- 只按可见行和预取行创建 `NativeMomentFeedItem`。
- 日期分组按需计算，不再在主线程遍历整份生活圈。
- 普通生活圈仍保留原 diffable 数据源，页面行为和排版不变。
