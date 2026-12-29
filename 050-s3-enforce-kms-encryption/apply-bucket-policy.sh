#!/usr/bin/env bash
# 顶云AWS爱好者 - 将强制 SSE-KMS 桶策略应用到演示桶
# 用法：bash apply-bucket-policy.sh <存储桶名称>
# 说明：读取同目录 s3-enforce-kms-encryption.json，把 <YOUR_BUCKET_NAME> 替换为实际桶名
#       （Resource 保留末尾 /*，PutObject 为对象级 API 必带），再调用 put-bucket-policy。
set -euo pipefail

BUCKET="${1:-}"
if [ -z "$BUCKET" ]; then
    echo "用法：bash apply-bucket-policy.sh <存储桶名称>" >&2
    exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
TEMPLATE="$SCRIPT_DIR/s3-enforce-kms-encryption.json"
REGION="${AWS_DEFAULT_REGION:-ap-northeast-1}"
TMP_POLICY="$(mktemp)"
trap 'rm -f "$TMP_POLICY"' EXIT

if [ ! -f "$TEMPLATE" ]; then
    echo "错误：找不到策略模板 $TEMPLATE" >&2
    exit 1
fi

sed "s/<YOUR_BUCKET_NAME>/$BUCKET/g" "$TEMPLATE" > "$TMP_POLICY"

echo "区域：$REGION"
echo "将强制 SSE-KMS 策略写入桶：$BUCKET"
aws s3api put-bucket-policy \
  --bucket "$BUCKET" \
  --policy "file://$TMP_POLICY" \
  --region "$REGION"
echo "策略已保存：Resource = arn:aws:s3::$BUCKET/*（其他上传方式将被拒绝）。"
