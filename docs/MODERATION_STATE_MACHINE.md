# 审核状态机设计

目标是对标大型内容审核平台的产品化能力，而不是把供应商 SDK 直接嵌进业务代码。
审核结果是证据，账号处罚是独立动作，两者必须分开保存。

## AI-first 原则

默认全部内容先由 AI 审核，并直接产生通过、限流、隐藏、撤回或转仲裁决定。

- AI 是主审核和执行引擎，不是只给人工审核员提供提示。
- 规则引擎负责秒级硬拦截；多模态模型负责语义、OCR、ASR 和视觉风险。
- 两个独立模型结论冲突时，由更高精度的仲裁模型或组合策略裁决。
- 人工只处理低置信度、重大处罚申诉、模型异常和抽查，不承接普通全量内容。
- 用户举报、申诉和人工改判结果进入离线评测集，用于后续模型和阈值升级。

## 四个独立状态

1. `content_state`：内容本身是否可展示。
2. `review_state`：当前审核流程走到哪一步。
3. `enforcement_state`：账号或功能是否被限制。
4. `appeal_state`：用户是否申诉、申诉是否被受理。

不能只做一个 `status` 字段。否则人工复审通过时，容易误解除封号、禁言或支付限制。

## 内容状态

```text
draft
  -> submitted
  -> processing
  -> visible_pending
  -> visible
  -> limited
  -> hidden
  -> deleted

submitted/processing/visible_pending
  -> rejected
```

说明：

- 聊天消息优先低延迟，允许 `visible_pending`。
- 高风险内容必须在扇出前拦截，不能先广播再撤回。
- `visible_pending` 只用于低风险或不确定内容，必须有自动复审超时。

## 审核状态

```text
created
  -> preprocessing
  -> machine_running
  -> auto_pass
  -> auto_restrict
  -> auto_recall
  -> manual_pending
  -> manual_running
  -> manual_pass
  -> manual_reject
  -> failed_retryable
  -> dead_letter

manual_pending/manual_running
  -> escalated
```

机审输出统一为：

```text
decision: pass | review | block
riskLevel: none | low | medium | high | critical
labels: string[]
scores: object
evidence: object
policyVersion: string
provider: string
providerRequestId: string
```

业务层只消费这套标准结果，不直接依赖火山、阿里或自研模型字段。

AI 决策策略必须包含：

```text
confidence
categoryScores
modelAgreement
policyRuleHits
recommendedActions
```

推荐动作不是最终结果，必须再由版本化策略引擎映射为内容动作和账号处罚。

## AI 仲裁

```text
规则/哈希快速检查
  -> 文本、图片、视频、音频多模型并行
  -> 风险分数融合
  -> 模型一致：自动执行
  -> 模型冲突：仲裁模型
  -> 仍不确定：死信队列 / 人工复核
```

- 高风险等级采用更保守阈值。
- 模型不可用不能默认放行，应降级到备用模型或安全挂起。
- AI 每次决定都记录模型名称、版本、提示词/策略版本、分数和证据摘要。
- 不允许在线直接自学习；新模型先离线评测、灰度、对比误杀率后才能上线。

## 账号处罚状态

```text
normal
  -> warned
  -> muted
  -> restricted
  -> suspended
  -> banned

warned/muted/restricted/suspended/banned
  -> appeal_hold
  -> normal | restriction_upheld
```

每条处罚单独保存：

- 触发依据：审核案件 ID、规则 ID、模型版本。
- 作用范围：发消息、评论、加好友、支付、登录。
- 生效时间和到期时间。
- 操作人和复核人。
- 申诉状态。
- 提前解除原因。

复审内容不等于自动解除账号处罚。

## 申诉状态

```text
not_appealed
  -> submitted
  -> triage
  -> reviewing
  -> accepted
  -> rejected
  -> closed

submitted/triage/reviewing
  -> withdrawn
```

高处罚等级必须由未参与首次处置的审核员复审。

## 状态迁移规则

每次迁移只允许通过一个命令入口完成：

```text
moderate.submit
moderate.machine_result
moderate.assign
moderate.decide
moderate.escalate
moderate.timeout
moderate.retry
enforcement.apply
enforcement.release
appeal.submit
appeal.decide
```

命令执行要求：

- `requestId` 幂等，重复请求返回同一个结果。
- `expectedVersion` 乐观锁，旧页面提交不会覆盖新状态。
- 状态变更、决定记录、审计事件和 outbox 在同一个数据库事务中写入。
- 非法迁移直接拒绝，不做“尽量执行”。

## 数据模型

### moderation_cases

```text
id
content_type
content_id
owner_user_id
owner_shard
content_state
review_state
risk_level
priority
policy_version
current_attempt
deadline_at
version
created_at
updated_at
```

### moderation_attempts

每次机审、人审或重试一条不可变记录：

```text
id
case_id
stage
provider
provider_request_id
request_hash
decision
risk_level
labels_json
evidence_ref
latency_ms
created_at
```

### moderation_decisions

```text
id
case_id
actor_type
actor_id
decision
reason_code
policy_version
review_round
created_at
```

### enforcement_actions

```text
id
case_id
user_id
action
scope
starts_at
expires_at
status
created_by
released_by
release_reason
version
```

### appeals

```text
id
case_id
user_id
state
reason
evidence_json
assigned_reviewer
decision
decision_reason
version
created_at
updated_at
```

### moderation_outbox

```text
id
aggregate_id
event_type
payload_json
version
created_at
delivered_at
```

## 多模态审核

一个内容可以同时拆成文本、图片、视频、音频、OCR 和 ASR 子任务。

- 子任务并行执行，汇总器等待完成或超时。
- 子任务结果按策略版本合并。
- 图片哈希、视频关键帧、音频转写和 OCR 结果都进入证据集。
- 任一 `critical` 命中可以直接阻断。
- 多个 `medium` 可以升级为人工审核。
- 供应商失败只重试该子任务，不重复提交整个案件。

## 审核队列

优先级建议：

- `P0`：儿童安全、恐怖暴力、严重违法、支付欺诈。立即阻断并升级。
- `P1`：高置信度违规、大量举报、传播速度快。分钟级处理。
- `P2`：不确定内容、普通人工复核。小时级 SLA。
- `P3`：历史抽查、模型回扫、策略验证。

领取任务使用租约：

- 审核员领取后生成 10 分钟租约。
- 超时自动释放，避免任务永久挂在一个审核员手里。
- 高风险案件双人独立审核，结论不一致升级第三人。
- 上述人工处理只用于 AI 低置信度或重大申诉，不作为全量内容默认路径。
- 审核员不能处理自己提交、举报或申诉的案件。

## IM 低延迟策略

聊天不能等待完整机审后才显示本地消息。

1. 先做本地和网关级极速检查：黑名单、哈希、规则、账号状态。
2. 明确高风险直接拒绝，不进入发送扇出。
3. 低风险内容先本地显示 `visible_pending`。
4. 机审在异步队列执行，通过后转 `visible`。
5. 判违规时写撤回事件，所有分片按消息 ID 幂等撤回。
6. 上传中的图片、视频和文件继续独立上传，不阻塞文本审核。

必须保证撤回、封禁、禁言和申诉都落在用户 owner shard，避免多分片各自维护一份真相。

## 回调与重试

- 供应商回调必须验签、校验时间窗口并幂等。
- 回调只更新对应 `moderation_attempts`，不能直接改处罚。
- 暂时失败使用指数退避和抖动。
- 超过最大次数进入 `dead_letter`，后台可人工重放。
- 所有重放使用原 `requestId`，不能生成第二份决定。

## 审计

审核日志不可删除，至少记录：

- 谁在什么时间对哪条内容做了什么决定。
- 使用的策略、模型、供应商和版本。
- 机审标签、分数和证据。
- 前状态、后状态和版本号。
- 是否双人复核、第二复核人是谁。
- 申诉是否推翻原结论，以及赔偿或恢复动作。

建议使用链式哈希证据流，后台只能追加和验证，不提供普通删除接口。

## 观测指标

- 自动通过率、自动拒绝率、转人工率。
- 人工推翻机审的比例。
- 不同标签的准确率、召回率和误杀率。
- 审核队列 P50、P95、P99 等待时间。
- 超时、重试、死信和回调积压。
- 发布后召回率。
- 申诉率、申诉成功率、处罚撤销率。
- 按策略版本和模型版本比较漂移。

## 第一期落地顺序

1. 建立四状态模型和迁移命令。
2. 建 SQLite 案件、决定、处罚、申诉、outbox 五张表。
3. 接入文本、图片、视频三个审核适配器。
4. 做人审工作台、租约和双人复核。
5. 做聊天消息异步撤回和账号独立处罚。
6. 最后再接申诉、策略回扫和指标看板。

## AI-first 实施规划

此阶段只做设计和验收标准，不接模型、不改现有发送链路。

### 阶段 0：规则和样本

交付物：

- 内容分类体系：涉政、色情、暴恐、诈骗、广告引流、辱骂骚扰、未成年人保护、违法交易等。
- 每类风险等级、默认动作、自动执行阈值和不可自动放行边界。
- 500–1,000 条脱敏样本集，覆盖文本、图片、二维码、视频关键帧、语音转写。
- 误杀申诉样本、边界样本、对抗样本和历史举报样本。

上线门槛：

- 产品、风控、审核、法务共同签字确认分类和默认动作。
- 每个标签都有正例、反例和“必须转仲裁”的例子。

### 阶段 1：案件模型和状态机

交付物：

- `moderation_cases`、`moderation_attempts`、`moderation_decisions`。
- `enforcement_actions`、`appeals`、`moderation_outbox`。
- 版本化状态迁移命令和非法迁移测试。
- 幂等、乐观锁、事务写入、outbox 重试和审计链。

上线门槛：

- 重复请求只产生一份案件和一个最终决定。
- 同一案件可完整回放每次模型、规则和人工结果。
- 内容复审不会误改账号处罚状态。

### 阶段 2：AI 审核编排器

交付物：

- 内容路由：文本、图片 OCR、视频关键帧、音频 ASR。
- 两个独立模型并行审核和一个仲裁模型。
- 模型超时、失败、限流、重试和备用模型切换。
- 统一结果：`decision/riskLevel/labels/confidence/scores/evidence`。
- 模型与策略版本记录，支持固定版本回放。

上线门槛：

- 模型不可用时不会默认放行。
- 同一输入在固定版本下可重放得到一致决定。
- 供应商接口故障不会阻塞主发送链路。

### 阶段 3：AI 自动处置

交付物：

- 版本化阈值和动作映射。
- 自动通过、自动限流、自动隐藏、自动撤回、自动限制功能。
- 高风险内容在广播前拦截。
- 普通聊天消息本地先显示，AI 异步通过或撤回。
- 累计违规、账号风险和处罚叠加规则。

上线门槛：

- 高危样本全部在扇出前拦截。
- 普通消息发送 P99 不被 AI 审核拖慢。
- 同一消息的撤回、处罚和恢复命令全部幂等。

### 阶段 4：人工例外和申诉

交付物：

- 只接收低置信度、模型冲突、模型异常和重大申诉。
- 任务租约、优先级、双人复核和超时释放。
- 申诉由未参与首次处置的审核员处理。
- AI 复查、人工改判和处罚恢复互不覆盖。

上线门槛：

- 人工队列只承接例外，不承接普通全量内容。
- 重大封号必须能追溯到模型证据、策略版本和复核记录。

### 阶段 5：观测和灰度

交付物：

- 自动通过率、自动处置率、转仲裁率、误杀率、漏放率。
- 队列 P50/P95/P99、超时率、死信率和供应商故障率。
- 按模型/策略版本比较效果。
- Shadow 模式：AI 只给结果、不执行动作。
- 灰度模式：仅对白名单内容自动执行。

上线门槛：

- 先 Shadow 运行，积累至少一周或足够样本。
- 误杀率和召回率达到预设标准后，才允许小流量自动处置。
- 指标异常可一键退回 Shadow 或仅人工例外模式。

## 明确不做

- 不在当前阶段接第三方审核账号或真实模型。
- 不修改消息发送、生活圈发布、上传和其他业务状态。
- 不在线自动训练模型。
- 不允许 AI 直接删除审计记录或覆盖历史决定。
- 不把内容审核状态和账号处罚状态合并成一个字段。

## 实施前需要确认

1. 第一版只做聊天文本和图片，还是同时包含生活圈和视频。
2. 使用哪两个主模型和一个仲裁模型。
3. 自动撤回后是否向用户展示具体违规分类。
4. 账号自动处罚的严重等级上限。
5. 证据和原始媒体保存周期。
6. 审核团队的例外队列 SLA。
