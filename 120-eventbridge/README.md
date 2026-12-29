# 120 创建事件总线与规则

这份素材对应 `120` 的课程实操演示，品牌为 **顶云AWS爱好者**。演示全部在 AWS EventBridge 与 SQS 中文控制台完成，全程东京区（`ap-northeast-1`），零邮箱依赖。自定义事件总线 `demo-events-bus`、规则 `demo-order-rule`、SQS 队列 `demo-events-queue` 实验结束后请全部删除。

## 文件说明

| 文件 | 用途 |
| --- | --- |
| `event-pattern.json` | 规则事件模式：`source` = `demo.orders`、`detail-type` = `Order Placed`、`detail.status` = `created` |
| `test-event-detail.json` | 「发送事件」页的事件详细信息（detail 对象） |
| `test-event.json` | 完整测试事件记录（source / detail-type / detail），供核对 |
| `cleanup.sh` | 移除目标并删除规则 → 删除自定义事件总线 → 删除 SQS 队列 → 只读复核 |

## 使用步骤

1. EventBridge 控制台 →「事件总线」→「创建事件总线」→ 类型选「自定义事件总线」→ 名称 `demo-events-bus` → 其余默认 → 创建。
2. SQS 控制台 →「创建队列」→ 标准队列 `demo-events-queue` → 其余默认 → 创建（不订阅主题、不开触发器）。
3. EventBridge 控制台 →「规则」→「创建规则」：名称 `demo-order-rule`，事件总线选 `demo-events-bus`（不要用默认总线），规则类型选带事件模式的规则。
4. 事件模式切到 JSON 编辑器，粘贴 `event-pattern.json`；校验通过后下一步；目标类型选 SQS 队列 → `demo-events-queue`；权限保持控制台默认 → 创建规则（状态已启用）。
5. EventBridge 控制台「发送事件」：事件总线选 `demo-events-bus`；事件源 `demo.orders`；详细类型 `Order Placed`；事件详细信息粘贴 `test-event-detail.json` → 发送。
6. SQS 控制台打开 `demo-events-queue` →「发送和接收消息」→「轮询消息」→ 点开消息查看正文（含 `source`、`detail-type`、`detail` 等字段）。
7. 清理：EventBridge 规则列表删除 `demo-order-rule` → 事件总线列表删除 `demo-events-bus` → SQS 删除 `demo-events-queue` → 复核列表为空（或执行 `cleanup.sh`）。

## 预期输出

- 创建规则后状态为「已启用」，绑定在自定义总线 `demo-events-bus` 上。
- 发送事件后控制台提示已发送并给出事件 ID；SQS 轮询出现一条事件消息。
- 消息正文为 EventBridge 事件 JSON：`source` 为 `demo.orders`、`detail-type` 为 `Order Placed`、`detail.status` 为 `created`，并带 `time`、`region`、`resources`、`account` 等标准字段。
- 若事件 `detail.status` 不是 `created`（或 source / detail-type 不匹配），规则不会把消息送进队列。

## 成本与安全

- EventBridge 与 SQS 均在免费额度内，本实验预期零费用。
- 事件正文的 `account` 字段是 12 位账号 ID、`id` 是随机事件 ID，分享或截图时请注意隐藏敏感信息；文件不含真实账号 ID、密钥或个人信息。
- 默认事件总线保持原样不删除；自定义事件总线与队列删除后零残留（队列 60 秒内不可重建同名）。
