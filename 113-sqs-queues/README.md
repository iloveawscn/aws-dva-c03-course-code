# 113 SQS 队列操作

这份素材对应 `113` 的课程实操演示，品牌为 **顶云AWS爱好者**。演示集中在 Amazon SQS 中文控制台与 AWS CloudShell，全程东京区（`ap-northeast-1`）。三只队列创建后全部删除，画面与命令中的账号 ID 均已脱敏。

## 文件说明

| 文件 | 用途 |
| --- | --- |
| `sqs-cli-commands.sh` | CloudShell 命令清单：`list-queues`、`send-message`（含 `--delay-seconds 10`）、`receive-message`（`--wait-time-seconds 0` 与 `10`）、长轮询对照发送命令 |
| `cleanup.sh` | 取消 `my-std` 的死信队列配置 → 依次删除 `my-fifo.fifo`、`my-std`、`my-dlq` → 只读复核（含 `QueueDeletedRecently` 60 秒提示） |

## 使用步骤

1. SQS 控制台创建标准队列 `my-std`：默认配置；最大消息大小默认与上限均为 1 MiB（2025-08 起，旧值 256 KB 已过时）；静态加密默认开启，保持默认。
2. 访问策略默认只有队列所有者可发送、可接收；重驱动允许策略先不启用。创建队列。
3. 创建 FIFO 队列 `my-fifo.fifo`（名称必须以 `.fifo` 结尾）：基于内容的去重、高吞吐量 FIFO（不开启）、去重范围（保持默认按队列）。
4. `my-std` →「发送和接收消息」：正文 `test message`，发送后「轮询消息」，接收计数变为 1；演示完勾选该消息并删除。
5. `my-fifo.fifo` →「发送和接收消息」：正文 `test message`、消息组 ID `group-1`、消息去重 ID `123456`，发送并轮询出现；把正文改为 `test message changed`、去重 ID 不变，再发送再轮询不出现（去重生效）；去重 ID 改为 `1234567`，发送轮询出现新消息。
6. 创建标准队列 `my-dlq`，在「重驱动允许策略」启用并按队列指定 `my-std`；回到 `my-std` →「死信队列」→ 编辑 → 启用 → 选择 `my-dlq` → 最大接收计数 `3` → 保存。
7. `my-std` 发送 `test message 3`，连续轮询并等默认 30 秒可见性超时（每轮间隔 ≥32 秒）：接收计数 1 → 2 → 3，下一轮消息从 `my-std` 消失；到 `my-dlq` 轮询可见 `test message 3`。
8. CloudShell（与队列同区）按 `sqs-cli-commands.sh` 执行：`aws sqs list-queues` 拿到队列 URL；`send-message` 发送 `test message`；`--delay-seconds 10` 发送 `test message 2`；`receive-message` 对比 `--wait-time-seconds 0`（短轮询立即返回空）与 `10`（长轮询挂起等待，另一窗口发送 `test-long-short-polling` 后瞬间收到）。
9. 清理：先在 `my-std` 取消死信队列配置，再依次删除 `my-fifo.fifo`、`my-std`、`my-dlq`，复核队列列表为空（或执行 `cleanup.sh`）。

## 预期输出

- `aws sqs list-queues` 返回三只队列的 URL 列表（含账号 ID，请注意保护隐私）。
- `send-message` 返回 `MessageId`；`--delay-seconds 10` 的消息约 10 秒后才可被接收。
- 短轮询 `wait-time-seconds 0` 空队列立即返回空响应；长轮询 `wait-time-seconds 10` 在等待窗口内收到消息时立即返回。
- 死信搬移后：`my-std` 中消息消失，`my-dlq` 中轮询可见 `test message 3`。

## 成本与安全

- SQS 标准与 FIFO 共享每月 100 万请求免费额度；CloudShell 免费，本实验预期零费用。
- 队列删除后 60 秒内不能重建同名队列（`QueueDeletedRecently`），本实验不需要重建。
- 文件不含真实账号 ID、密钥或个人信息；所有资源用完即删。
