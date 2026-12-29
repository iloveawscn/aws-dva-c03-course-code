#!/usr/bin/env bash
# 顶云AWS爱好者 - 两步验证桶策略是否强制 SSE-KMS
# 用法：bash verify-uploads.sh <存储桶名称>
# 前置：已执行 bash apply-bucket-policy.sh <存储桶名称>
# 预期：1) 默认上传（SSE-S3）被拒绝 AccessDenied；2) 指定 --sse aws:kms 上传成功；
#       3) head-object 返回 aws:kms（默认使用 AWS 托管密钥 aws/s3）。
set -euo pipefail

BUCKET="${1:-}"
if [ -z "$BUCKET" ]; then
    echo "用法：bash verify-uploads.sh <存储桶名称>" >&2
    exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
TEST_FILE="$SCRIPT_DIR/sample-upload.txt"
REGION="${AWS_DEFAULT_REGION:-ap-northeast-1}"
ERR_FILE="$(mktemp)"
trap 'rm -f "$ERR_FILE"' EXIT
export AWS_DEFAULT_REGION="$REGION"

if [ ! -f "$TEST_FILE" ]; then
    echo "错误：找不到测试文件 $TEST_FILE" >&2
    exit 1
fi

echo "== 1) 默认上传（未指定密钥，预期被拒绝 AccessDenied）=="
if aws s3 cp "$TEST_FILE" "s3://$BUCKET/sample-upload.txt" --region "$REGION" 2>"$ERR_FILE"; then
    echo "意外：默认上传成功了，请检查桶策略是否已保存并生效。" >&2
    exit 1
else
    echo "已按预期被拒绝，错误摘录："
    grep -m1 -i -E "AccessDenied|Access Denied" "$ERR_FILE" || cat "$ERR_FILE"
fi

echo "== 2) 指定 SSE-KMS 上传（预期成功，使用 AWS 托管密钥 aws/s3）=="
aws s3 cp "$TEST_FILE" "s3://$BUCKET/sample-upload.txt" --sse aws:kms --region "$REGION"

echo "== 3) 核验对象加密方式（预期 aws:kms）=="
ENCRYPTION="$(aws s3api head-object --bucket "$BUCKET" --key "sample-upload.txt" --query 'ServerSideEncryption' --output text --region "$REGION")"
echo "ServerSideEncryption = $ENCRYPTION"
if [ "$ENCRYPTION" != "aws:kms" ]; then
    echo "核验失败：预期 aws:kms，实际 $ENCRYPTION" >&2
    exit 1
fi
echo "验证通过：SSE-S3 被拒，SSE-KMS 放行。"
