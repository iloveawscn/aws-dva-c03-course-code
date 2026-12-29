# 116 简单无服务器应用

这份素材对应 `116` 的课程实操演示，品牌为 **顶云AWS爱好者**。演示全部在 AWS SNS、SQS、Lambda、CloudWatch 与 IAM 中文控制台完成，全程东京区（`ap-northeast-1`），零邮箱依赖。链路：SNS 主题 `send-notification` → SQS 队列 `my-sqs-queue`（订阅主题）→ Lambda 函数 `my-serverless-function`（Python 3.13，SQS 触发器）→ CloudWatch 日志。

## 文件说明

| 文件 | 用途 |
| --- | --- |
| `lambda_function.py` | 粘贴到 Lambda 控制台的函数代码：逐条打印 SQS 记录正文，并解析 SNS 通知外壳打印 Subject / Message |
| `test-message.json` | SNS 发布消息的两个字段值：Subject `my-serverless-app`、Message `Sending a message from SNS` |
| `cleanup.sh` | 删函数 → 删队列 → 删主题 → 删日志组 → 按需删自动新建执行角色 → 只读复核（含 `QueueDeletedRecently` 60 秒提示） |

## 使用步骤

1. SNS 控制台 →「主题」→「创建主题」：类型标准主题，名称 `send-notification`，其余默认 → 创建。
2. SQS 控制台 →「创建队列」：标准队列 `my-sqs-queue`，其余默认 → 创建。队列详情 →「SNS 订阅」→「订阅 Amazon SNS 主题」→ 选 `send-notification` → 保存（控制台自动补队列策略）。
3. Lambda 控制台 →「创建函数」→ 从头开始：函数名 `my-serverless-function`，运行时 Python 3.13，执行角色选「创建具有基本 Lambda 权限的新角色」→ 创建。代码编辑器粘贴 `lambda_function.py` → 部署。
4. Lambda 详情 →「配置」→「权限」→ 点击执行角色名称跳转 IAM →「添加权限」→「附加策略」→ 搜索并附加 `AWSLambdaSQSQueueExecutionRole`。
5. 回 SQS 控制台 →「Lambda 触发器」→「配置 Lambda 函数触发器」→ 选 `my-serverless-function` → 保存；等状态变成已启用。
6. SNS 控制台 → 主题 `send-notification` →「发布消息」：主题 `my-serverless-app`，消息正文 `Sending a message from SNS` → 发布。
7. Lambda 控制台 → `my-serverless-function` →「监控」→「查看 CloudWatch 日志」→ 打开最新日志流，核对 `Received message body`、`Subject: my-serverless-app`、`Message: Sending a message from SNS`。
8. 清理：删函数 → 删队列 → 删主题 → 删日志组 → 按需删自动新建执行角色 → 列表复核为空（或执行 `cleanup.sh`）。

## 预期输出

- SQS 队列「SNS 订阅」显示一条协议为 Amazon SQS 的订阅，端点为 `my-sqs-queue`。
- Lambda 触发器状态「已启用」。
- CloudWatch 日志流事件包括：
  - `Received message body: {...SNS 通知信封 JSON...}`
  - `Subject: my-serverless-app`
  - `Message: Sending a message from SNS`
- 全程无任何邮箱订阅或邮件确认。

## 成本与安全

- SNS、SQS、Lambda、CloudWatch Logs 均在免费额度内，本实验预期零费用。
- SNS 通知信封与日志可能含 TopicArn/QueueArn 与 12 位账号 ID，分享或截图时请注意隐藏敏感信息；文件不含真实账号 ID、密钥或个人信息；所有资源用完即删。
- 队列删除后 60 秒内不可重建同名（`QueueDeletedRecently`），本实验无需重建。
