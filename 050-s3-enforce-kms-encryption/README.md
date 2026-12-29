# 使用 KMS 强制加密（桶策略模板与验证脚本）

品牌：**顶云AWS爱好者**。本目录对应 `050` 实操课「使用 KMS 强制加密」：2023 起 S3 默认已强制开启 SSE-S3（不可关闭），本课用一条桶策略把上传加密级别强制升级为 SSE-KMS——凡未声明 `aws:kms` 的 `PutObject` 一律拒绝。

## 文件清单

- `s3-enforce-kms-encryption.json`：桶策略模板（已脱敏占位模板）。单条 `Deny` `s3:PutObject`，`Resource` 为 `arn:aws:s3:::<YOUR_BUCKET_NAME>/*`（对象级 API 必带 `/*`），条件 `StringNotEquals: {"s3:x-amz-server-side-encryption": "aws:kms"}`。
- `apply-bucket-policy.sh`：替换 `<YOUR_BUCKET_NAME>` 为实际桶名后调用 `aws s3api put-bucket-policy`。
- `verify-uploads.sh`：两步验证——默认上传预期 `AccessDenied`；`--sse aws:kms` 上传预期成功，并用 `head-object` 核对 `ServerSideEncryption=aws:kms`（默认走 AWS 托管密钥 `aws/s3`，不创建客户托管 CMK）。
- `cleanup.sh`：清空并删除演示桶（仅处理 `hol-kms-demo-` 前缀桶）。
- `sample-upload.txt`：纯文本测试文件（无隐私/版权内容）。

## 使用方式

先在控制台或 CLI 创建演示桶（全局唯一，区域 `ap-northeast-1`）：

```bash
BUCKET="hol-kms-demo-$(date +%Y%m%d)"
aws s3 mb "s3://$BUCKET" --region ap-northeast-1
bash apply-bucket-policy.sh "$BUCKET"
bash verify-uploads.sh "$BUCKET"
bash cleanup.sh "$BUCKET"
```

## 预期结果

| 步骤 | 操作 | 结果 |
| :--- | :--- | :--- |
| 1 | 默认上传 `sample-upload.txt`（SSE-S3） | `AccessDenied`（被桶策略拒绝） |
| 2 | `aws s3 cp ... --sse aws:kms` | 成功 |
| 3 | `aws s3api head-object --query ServerSideEncryption` | `aws:kms`（默认 AWS 托管密钥 `aws/s3`） |

## 控制台对应步骤（中文界面）

1. 「创建存储桶」→ 桶名 `hol-kms-demo-<当天日期>` → 东京 `ap-northeast-1` → 其余默认（默认加密 SSE-S3）。
2. 「属性」复制桶 ARN → 「权限 → 存储桶策略 → 编辑」粘贴策略，将 `<YOUR_BUCKET_NAME>` 替换为桶名（保留 `arn:aws:s3:::<桶名>/*`）→ 「保存更改」。
3. 「对象 → 上传 → 添加文件 → 属性 → 服务器端加密」默认上传 → 预期 `Access Denied`。
4. 重新上传：「指定加密密钥」→「覆盖存储桶设置」→「AWS Key Management Service 密钥（SSE-KMS）」→ 选 AWS 托管密钥 `aws/s3` → 上传成功；对象「属性 → 服务器端加密」显示 SSE-KMS。
5. 清理：「对象」删除测试文件 → 「存储桶」列表删除演示桶（输入桶名确认）。

## 考点与成本说明

- 对象级 API 的 `Resource` 必须是 `arn:aws:s3:::<bucket>/*`；只写桶 ARN 不匹配对象级请求。
- 条件键 `s3:x-amz-server-side-encryption` 取 `aws:kms` 才放行；若要锁定某把客户托管密钥，可再加 `s3:x-amz-server-side-encryption-aws-kms-key-id` 条件。
- 桶策略只控制加密方式；密钥本身的权限由 KMS 密钥策略控制。
- 实验全程使用 AWS 托管密钥 `aws/s3`，不创建客户托管 CMK（约 $1/月），费用 $0 量级。
- 桶 ARN 含 12 位账号 ID，截图与日志分享时一律脱敏，不展示真实账号信息。
