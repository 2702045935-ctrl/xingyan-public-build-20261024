# 星言最新交接基线

> 上下文压缩或重启后先读本文件和仓库根目录 `AGENTS.md`。本文件记录当前已交付基线、不可破坏约束、验证流程和下一版待办；不要凭记忆猜测改动范围。

## 1. 工作区与分支

- 工作区：`C:\Users\Administrator\Documents\Codex\2026-10-22\kan\raised-video-dock-261211`
- 分支：`codex/conversation-imessage-only`
- 远端：`public-build` → `https://github.com/2702045935-ctrl/xingyan-public-build-20261024.git`
- 最近已交付提交：`72d96a94`（`Break iOS 27 launch generic recursion`）
- 交接文档提交：`bca33fd5`
- 该提交之前的交付主提交：
  - `11f7b36e` — 全局横屏小型 iPad 导航、左右会话与加号功能面板
  - `e2948a40` — 小星真实 AI 服务、文件/图片文字识别、语音链路

## 2. 最新可用 IPA

- 本地交付目录：
  `deliveries\星言-启动闪退修复-20261231-1808`
- IPA：
  `deliveries\星言-启动闪退修复-20261231-1808\Luchat.ipa`
- Release：
  `ipa-20261231-1719`
- GitHub Actions run：`52938418099`
- `CFBundleVersion`：`2612311719`
- SHA-256：
  `1848398e6c129c02cda3eedb4ae6854a41483c75aa112641c9c74c9c1228e63a`
- 该包已经过完整 Release 编译、上传，ZIP 完整性与可执行文件检查通过。
- `52938418099` 的 Release 步骤遇到 GitHub HTTP 500；同一份已校验
  Actions 产物已手工补发为 Release `ipa-20261231-1719`，没有重新构建或
  替换文件。
- 交付时手机已从 USB 断开，真机安装/启动复核尚待手机重新连接。

不要拿旧 IPA 代替新包。交付前必须确认 GitHub Actions 最新 run 的
`conclusion == success`，并下载该 run 对应 Release 的 `Luchat.ipa`。

## 3. 当前已经交付的能力

### 小星助手

- 宿主通过 `Sources/XiaoxingAssistantHostView.swift` 调
  `API.shared.aiXiaoxing`，服务端为 `POST /api/ai/xiaoxing`。
- 真实文本模型对话、最近 20 轮上下文、深度思考提示、联网搜索。
- PDF 与文本文件本地提取正文；图片通过 Vision OCR 提取文字。
- 系统语音识别输入、轮式语音通话、`AVSpeechSynthesizer` 回答朗读。
- 失败时明确报错，不把未接通伪造成成功。
- 图片生成、视频生成、智能体广场尚未接入，界面必须明确说明。
- 隔离模块：
  `Modules/XingyanAssistantFeature`
  内不得出现 `API.`、`URLSession`、`Realtime.`、`WebSocket` 等宿主实现。

### 横屏与小型 iPad

- 主界面和二级导航在横屏保持可用。
- 手机横屏宽屏启用 `DeviceNavigationRail`；内容区自己扣除导航栏宽度。
- 会话横屏方向固定为：
  - 左侧：会话列表；进入加号后临时变成加号抽屉/功能面板。
  - 右侧：当前聊天始终保留。
  - 左栏返回后恢复会话列表，不重建右侧聊天。
- 已路由到左栏的加号功能包括：照片、相机、手写/涂鸦、文件、位置、
  转账、红包、名片、音乐、礼物、语音/视频选择及机器人通话。
- 这套结构是 iMessage / iPad 的左右信息架构；不要宣称与苹果私有实现
  每个像素和材质完全一致。

### 输入与按钮动效

- 聊天输入框内任意位置点击都会触发一次单代际 q 弹；
- 动画通过异步路径与状态控制器隔离，不参与 UIKit 焦点事务；
- 会话页菜单和通讯录加号共用 `NativeNavMenuControl`，有缩放、渐变高光、
  阴影和触觉反馈。

## 4. 红线与用户偏好

- **不要动消息滚动、预取、分页和虚拟列表内核。** 样式应收在独立动画层或
  容器层，不能为视觉修改重写主数据路径。
- **不要动生活圈、视频、音乐、游戏等已通过压力测试的内核。**
- 不用临时补丁掩盖问题；修根因，修后跑完整门禁。
- 不伪造未接入能力，不用“本地预览/演示成功”冒充真实服务。
- 动画必须允许中断、支持 Reduce Motion，且不能阻塞输入、布局或滚动。
- 用户要求系统级、平台级、iMessage / Apple 水准；不能用廉价装饰或破坏
  层级换观感。
- 不要随意改成统一纯色。用户多次强调颜色层级、通透、对比度、月球灰和
  深浅主题各自规则，修改前必须对照当前基线页面。
- 用户非常反感反复取消构建。新 run 触发后不要取消；确认代码和本地门禁
  完整后再触发。
- 用户要求“下一版”的项不要混入当前版本，尤其是加号点击时输入框缩短。

### 已定位并修复的闪退

- 旧包 `2612311621` 在 2026-12-31 17:11 连续产生 6 份 `CHRIS-*.ips`。
- 崩溃是主线程 `EXC_BAD_ACCESS / KERN_PROTECTION_FAILURE`，栈顶为
  `swift_getTypeByMangledName` 递归展开泛型元数据，触发点是启动时
  `NavigationStack.init(path:root:)`。
- 根因是横屏改造后 `ChatsView` 根修饰链的 SwiftUI 泛型嵌套过深，iOS 27
  在启动时递归解码类型元数据并压穿保护栈；不是内存、网络、数据库或
  小星服务问题。
- 修复只在 `ChatsView` 的 `NavigationStack` 根内容边界加入 `AnyView`
  类型擦除，没有更换消息滚动、虚拟列表、预取或分页内核。
- 旧错误包不可继续使用；新包构建版本为 `2612311719`。

## 5. 下一版明确待办

1. 补齐 iMessage 的 Apple 动效体系，包括：
   - 加号点击时输入胶囊收拢、退出时展开；
   - 发送/回弹、面板进出、长按菜单、拖拽、选中、撤回、未读跳转和状态切换；
   - 使用独立动画层，不碰消息滚动和分页内核。
2. 用户要求“每一个 Apple 动效都补上”，但当前版本明确属于下一版。
3. 图片生成、视频生成、智能体广场仍属于未接入能力，除非后续提供真实服务。
4. 全局横屏还需要继续逐页验收二级页面、弹层和键盘状态；当前只可确认已
   实现全局横屏导航框架与聊天左右架构，不应虚报所有页面均完成像素验收。

## 6. 已知工作区状态

以下内容在最近交付时是用户已有/未提交工作，不要清理或误提交：

- `Sources/MainTab.swift` 中 Watch 相关未提交改动；
- `Sources/WatchCompanionBridge.swift`
- `WatchApp/`
- `server/public/emoji/packs-v2.json`
- `diagnostics/`、`deliveries/`、`work/` 以及大量诊断图片；
- 根目录旧图标备份、`$null`、`$null)` 等杂项。

`Sources/MainTab.swift` 只有在需要横屏/导航改动时才做部分暂存；绝不能把
其中无关的 Watch 改动一并提交。

## 7. 验证与出包

本地完整门禁：

```powershell
powershell -ExecutionPolicy Bypass -File tools/run-workflow-verifications.ps1
```

核心锁：

```powershell
D:\AI\Python312\python.exe tools\update-core-lock.py --check
```

若修改了锁文件中的路径，先用脚本显式更新对应路径，不允许绕过锁检查：

```powershell
D:\AI\Python312\python.exe tools\update-core-lock.py -- <repo-relative-path>
D:\AI\Python312\python.exe tools\update-core-lock.py --protected <repo-relative-path>
```

触发正式包：

```powershell
gh workflow run build-ios.yml `
  --repo 2702045935-ctrl/xingyan-public-build-20261024 `
  --ref codex/conversation-imessage-only
```

完整流程通常需要 51–61 分钟；Release 编译本身可能占 30–50 分钟。
触发后不要因为慢而取消。成功后再从新 Release 下载 `Luchat.ipa` 到新的
`deliveries\...` 文件夹，核对 SHA-256、`CFBundleVersion` 和 ZIP 完整性。

## 8. 恢复工作时的最短步骤

1. 读本文件与 `AGENTS.md`。
2. `git status --short`，区分已提交基线、用户未提交改动和诊断产物。
3. `git log -6 --oneline` 确认最新提交与已交付版本。
4. 明确本轮只改哪些文件；不要使用 `git add -A`。
5. 先跑对应验证，再跑完整 286 项门禁。
6. 静态门禁全过后才触发 Release 构建。
