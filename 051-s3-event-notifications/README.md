# S3 事件通知（策略模板与清理脚本）

品牌：**顶云AWS爱好者**。本目录对应 `051` 实操课「S3 事件通知」：创建 S3 存储桶 → SNS 标准主题 → SQS 标准队列的扇出链路，上传文件后直接在 SQS 控制台轮询消息，查看完整的 `ObjectCreated:Put` JSON 事件载荷。生产告警时也可以给同一个 SNS 主题添加电子邮件订阅，在收件箱点确认链接即可收到提醒；本实验不依赖个人邮箱。

## 文件清单

- `sns-access-policy.json`：SNS 主题资源访问策略模板（已脱敏占位模板）。允许 S3 服务执行 `sns:Publish`，资源限定演示主题 ARN，条件 `aws:SourceArn` 限定源存储桶、`aws:SourceAccount` 限定当前账号，防止混淆代理。
- `sample-upload.txt`：纯文本测试文件（无隐私/版权内容），上传后触发对象创建事件。
- `cleanup.sh`：按顺序删除 SQS 队列 `hol-demo-s3-events-q`、SNS 主题 `hol-demo-s3-events`（订阅随主题删除）、清空并删除 `hol-s3-events-` 前缀演示桶；安全保护只处理演示前缀。
- `README.md`：本说明。

## 占位符替换

录制或手动复现时，把 `sns-access-policy.json` 里的占位符替换为控制台实际值：

| 占位符 | 替换为 |
| :--- | :--- |
| `<S3_SERVICE_PRINCIPAL>` | 控制台策略生成器给出的 S3 服务主体值 |
| `<YOUR_REGION>` | 当前区域，例如 `ap-northeast-1` |
| `<YOUR_ACCOUNT_ID>` | 当前账号的 12 位账号 ID（请替换为自己的值，切勿提交到仓库） |
| `<YOUR_TOPIC_NAME>` | 演示主题名 `hol-demo-s3-events` |
| `<YOUR_BUCKET_NAME>` | 演示桶名 `hol-s3-events-<当天日期>` |

## 使用方式

在中文控制台操作；实验后清理：

```bash
BUCKET="hol-s3-events-$(date +%Y%m%d)"
bash cleanup.sh "$BUCKET"
```

## 控制台对应步骤（中文界面）

1. S3「创建存储桶」→ 桶名 `hol-s3-events-<当天日期>` → 东京 `ap-northeast-1` → 其余默认。
2. SNS「主题 → 创建主题」→ 名称 `hol-demo-s3-events` → 标准型。
3. SQS「创建队列」→ 名称 `hol-demo-s3-events-q` → 标准队列；回 SNS 主题「订阅 → 创建订阅」→ 协议 SQS → 选该队列 ARN。
4. S3 桶「属性 → 事件通知 → 创建事件通知」→ 名称 `upload-event` → 全部对象 → 事件类型「所有对象创建事件」→ 目标 SNS 主题 `hol-demo-s3-events` → 先保存观察「无法验证以下目标配置」报错。
5. SNS 主题「访问策略 → 编辑」→ 粘贴替换好占位符的 `sns-access-policy.json` → 保存。
6. 回事件通知再次保存成功 → 上传 `sample-upload.txt` → SQS 队列「发送和接收消息 → 轮询消息」→ 点开消息查看 JSON 事件载荷。
7. 清理：删 SQS 队列 → 删 SNS 主题 → 删 S3 对象 → 删演示桶（输入桶名确认）。

## 预期事件载荷字段

| 字段 | 预期值/含义 |
| :--- | :--- |
| `eventSource` | `aws:s3` |
| `eventName` | `ObjectCreated:Put` |
| `awsRegion` | `ap-northeast-1` |
| `eventTime` | 上传时刻的时间戳 |
| `s3.bucket.name` | `hol-s3-events-<当天日期>` |
| `s3.object.key` | `sample-upload.txt` |
| `userIdentity.principalId` | 触发上传的主体标识（敏感字段，外部分享时请脱敏） |
| `sourceIPAddress` | 上传请求源 IP（敏感字段，外部分享时请脱敏） |

## 考点与成本说明

- S3 事件通知是桶级配置，目标支持 SNS 标准主题、SQS 标准队列和 Lambda；**FIFO 主题不能作为 S3 事件通知目标**。
- 保存事件通知报「无法验证以下目标配置」时，先检查目标资源策略：SNS 主题需允许 S3 服务 `sns:Publish`，SQS 队列需允许 S3 写入。
- SNS 主题访问策略用 `aws:SourceArn` + `aws:SourceAccount` 限定来源，防止其他桶或其他账号借主题发消息。
- SNS 支持多订阅者扇出；SQS 提供缓冲、可见性超时与死信队列，适合异步消费与重试。
- 实验全程使用 S3、SNS、SQS 的极少量请求，免费额度内费用 **$0**；实验结束后按 `cleanup.sh` 顺序清理。
- 账号 ID、ARN 与源 IP 涉及敏感信息请勿外泄，本仓库文件不含真实账号信息。
