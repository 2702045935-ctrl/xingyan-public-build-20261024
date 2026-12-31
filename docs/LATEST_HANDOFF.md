# 星言最新交接基线

> 上下文压缩或重启后先读本文件和仓库根目录 `AGENTS.md`。本文件记录当前已交付基线、不可破坏约束、验证流程和下一版待办；不要凭记忆猜测改动范围。

## 1. 工作区与分支

- 工作区：`C:\Users\Administrator\Documents\Codex\2026-10-22\kan\raised-video-dock-261211`
- 分支：`codex/conversation-imessage-only`
- 远端：`public-build` → `https://github.com/2702045935-ctrl/xingyan-public-build-20261024.git`
- 最近已交付提交：`b496335c`（`Fix chat scheme getter return`）
- 本次交付包含：
  - `b496335c` — 修复聊天配色 getter 的 Swift 编译返回语句
  - `6469dbc2` — 冬季改为克制的中性石墨夜雪，去掉蓝色、城堡和密集光效
  - `cddc77eb` — 用户可按账号关闭冬日主题，立即恢复系统外观
  - `ab7f1c63` — 会话长按预览去掉全部返回、视频、输入框与按钮
  - `bdd9d2f0` / `f8897946` — 横屏游戏通过全屏容器和原生 resize 重排，不拉伸裁切
  - `7424f95b` — 横屏生活圈滚动时顶部导航、时间轴整组淡出
  - `ff22a4c9` / `168d924d` — iPhone Duo 书本式横竖屏满幅适配与 iOS 27 编译兼容
  - `6cf5d6ac` — 手写画布真正铺满全屏，任意位置可写
  - `eebee621` — 竖屏加号抽屉覆盖输入框，不再联动抬升输入框

## 2. 最新可用 IPA

- 本地交付目录：
  `deliveries\星言-iPhoneDuo-全适配-20261231-2338`
- IPA：
  `deliveries\星言-iPhoneDuo-全适配-20261231-2338\Luchat.ipa`
- Release：
  `ipa-20261231-233751`
- GitHub Actions run：`53047662221`
- `CFBundleVersion`：`2701010645`
- SHA-256：
  `9c5b73242f78d86e661fd0260b46b6e79e2390ac2005cff3455c8adcc8807141`
- 该包已经过完整 Release 编译、上传，ZIP 完整性与可执行文件检查通过。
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
- iPhone Duo 只在“非 iPad 且实时视口短边 ≥ 600”的展开态进入书本布局；
  展开竖屏和横屏都使用侧底栏、会话双栏及世界/生活圈/游戏/音乐宽布局，
  折叠外屏和普通直板 iPhone 保留原小屏/手机横屏行为。
- 横屏所有辅助面板返回键统一位于侧底栏正下方；聊天顶部与生活圈顶部在
  横屏滚动时整组淡出，停止或回顶恢复。

### 输入与按钮动效

- 聊天输入框内任意位置点击都会触发一次单代际 q 弹；
- 动画通过异步路径与状态控制器隔离，不参与 UIKit 焦点事务；
- 会话页菜单和通讯录加号共用 `NativeNavMenuControl`，有缩放、渐变高光、
  阴影和触觉反馈。
- 聊天回应采用两段式 iMessage tapback 尾巴；加入时带扩散光环、弹性
  附着和原消息气泡轻压回弹，取消时收回气泡，并以代际编号隔离 cell 复用。

### 会话页长按小窗

- `NativeChatMenuPreviewController` 使用 UIKit 原生长按、拖动和 UIMenu。
- 小窗宽度约 296–390pt、高度最高 470pt，横屏自动收紧为约 268–350pt 宽。
- 小窗是纯视觉预览，只保留头像、标题、时间、未读状态和消息气泡；
  返回、视频、输入框、加号、麦克风与任何操作控件都必须留在 UIKit 外部
  长按菜单，不得塞回预览；没有改写消息列表内核。

### 桌面 App 图标

- `tools/generate-star-orbit-icon.py` 生成星轨、星体阴影、液态星体和细节
  四个透明层，包含轨道内阴影与高光轨、钴蓝透射、内缘暗折射和光谱回弹。
- `tools/build-liquid-icon-assets.py` 生成 Light / Dark / Tinted、120px、
  180px 和三态预览；Icon Composer 材质为独立光照、开启镜面高光、
  blur-material 0.38、translucency 0.88。

### 节日、冬季与礼物卡

- `FestivalKind` 包含 15 类主题；管理员可在
  `我的 → 设置 → 通用 → 外观与显示 → 节日主题管理` 逐项预览。
- 会话列表、打开的聊天页、通讯录、世界、我的页使用同一节日画布；
  视频、照片查看器、相机、文件和通话页不覆盖节日层。
- 冬季主题覆盖每年 12 月 1 日至次年 2 月底，具体节日优先。
  使用中性石墨黑、银灰月光和纯白雪，不使用蓝色；日常页不画城堡，
  插画只用于正式节日卡。前景雪 7–10 粒、背景雪 8–12 粒，无密集星芒；
  Reduce Motion、低电量、过热和隐藏页面暂停。
- 用户可在 `设置 → 外观与显示` 或新版设置通用页关闭“冬日飘雪主题”；
  偏好按账号保存，关闭后当前冬季 occasion 变空，所有页面恢复系统浅/深色。
- 节日祝福使用正式礼物卡，包含纸面纹理、双层箔边、压印徽章、
  轻微扫光和横屏紧凑布局。
- 节日背景光场为静态分层，动态粒子独立 Canvas；不得把效果接入
  消息滚动、虚拟列表或预取内核。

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

## 5. 当前边界与后续待办

1. 会话页长按小窗、回应动效、桌面液态图标和小星助手玻璃升级均已包含
   在本包内；后续视觉调参仍不得改写消息滚动、预取或虚拟列表内核。
2. 苹果原版拟我表情捏脸器和渲染器没有公开 SDK；当前能力是导入用户从
   系统信息复制的拟我表情，不应宣称 App 内自带苹果原版捏脸器。
3. 数码点触、火球等只能做星言自研效果；没有公开原版渲染器，现代
   iPhone 也没有真实 3D Touch 压力数据。
4. 图片生成、视频生成、智能体广场仍属于未接入能力，除非后续提供真实服务。
5. 交付手机未连接，真机安装、启动、连续旋转和性能复核仍待设备重新连接。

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
