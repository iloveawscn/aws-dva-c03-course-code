# 创建 CloudTrail 跟踪（参数清单与清理说明）

品牌：**顶云AWS爱好者**。本目录对应 `183` 实操课「创建 CloudTrail 跟踪」：在 2026 中文控制台创建管理事件跟踪 `demo-management-trail`，投递到自动创建的 S3 存储桶，日志文件验证开启、SSE-KMS 保持关闭以维持零成本，最后删除跟踪并清空日志桶。

## 文件清单

- `trail-params.md`：跟踪名称、区域、存储桶、事件选择（仅管理事件读取+写入）、日志文件验证、SSE-KMS、CloudWatch Logs 集成、多区域等参数清单，控制台步骤摘要、考点口径与清理顺序。
- `cleanup.sh`：清理脚本——删除 `demo-management-trail` 跟踪 → 清空并删除 `aws-cloudtrail-logs-` 前缀日志桶（若传入 `--bucket`）→ 只读复核跟踪已不存在。只处理 `aws-cloudtrail-logs-` 前缀桶，避免误删账号既有桶。
- `README.md`：文件清单、使用方式、预期结果、成本与清理说明。

## 使用方式

在 CloudTrail 中文控制台创建跟踪（参数见 `trail-params.md`）。实验后清理：

```bash
bash cleanup.sh --trail demo-management-trail --bucket aws-cloudtrail-logs-<账号标识>-<随机后缀>
```

也可以只删跟踪（不传 `--bucket`），再到 S3 控制台手动清空并删除本次自动创建的日志桶。区域默认 `ap-northeast-1`，可用 `--region` 覆盖。

## 预期结果

- 跟踪列表出现 `demo-management-trail`，详情页显示多区域跟踪已启用、日志文件验证已启用、存储位置为自动创建的 `aws-cloudtrail-logs-` 桶。
- 约 5 分钟后 S3 桶内出现 `AWSLogs/<账号ID>/CloudTrail/<区域>/<年>/<月>/<日>/*.json.gz`。
- 清理后：跟踪列表无 `demo-management-trail`；S3 存储桶列表无本次自动创建的 `aws-cloudtrail-logs-` 桶；账号既有受保护桶不受影响。

## 成本与安全

- 账号首条管理事件跟踪免费；仅开启管理事件（读取 + 写入），不勾选数据事件与 Insights 事件；不开启 SSE-KMS 自定义密钥；不勾选 CloudWatch Logs 集成；极少量 S3 日志（数分钟、< 1 MB）实验结束后请立即删除，费用 $0。
- S3 路径、跟踪 ARN 与桶名可能含 12 位账号 ID：截图与日志分享时一律脱敏，不展示真实账号信息。
- `cleanup.sh` 只处理 `aws-cloudtrail-logs-` 前缀桶，且需显式传入 `--bucket` 才执行 S3 清理。
