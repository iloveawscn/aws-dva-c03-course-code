#!/usr/bin/env bash
# 顶云AWS爱好者 - 清理演示用客户托管 KMS 密钥（计划删除，最短 7 天等待期）
# 用法：bash cleanup.sh
# 行为：按别名 alias/hol-demo-cmk 解析密钥 ID -> 幂等提交 7 天计划删除 -> 复核状态
# 安全保护：只处理固定演示别名 alias/hol-demo-cmk，不触碰账号其他密钥。
set -euo pipefail

ALIAS="alias/hol-demo-cmk"
REGION="${AWS_DEFAULT_REGION:-ap-northeast-1}"
export AWS_DEFAULT_REGION="$REGION"

echo "区域：$REGION"

KEY_ID="$(aws kms describe-key --key-id "$ALIAS" --region "$REGION" --query 'KeyMetadata.KeyId' --output text 2>/dev/null || true)"
if [ -z "$KEY_ID" ] || [ "$KEY_ID" = "None" ]; then
    echo "未找到演示别名 $ALIAS，无需清理。"
    exit 0
fi

STATUS="$(aws kms describe-key --key-id "$KEY_ID" --region "$REGION" --query 'KeyMetadata.KeyState' --output text)"
echo "找到演示密钥：$KEY_ID（当前状态：$STATUS）"

if [ "$STATUS" = "PendingDeletion" ]; then
    echo "密钥已处于等待删除状态，无需重复提交。"
    exit 0
fi

echo "提交计划密钥删除：等待期 7 天（最短等待期）"
aws kms schedule-key-deletion \
  --key-id "$KEY_ID" \
  --pending-window-in-days 7 \
  --region "$REGION"

FINAL_STATUS="$(aws kms describe-key --key-id "$KEY_ID" --region "$REGION" --query 'KeyMetadata.KeyState' --output text)"
echo "当前状态：$FINAL_STATUS"
echo "已确认演示密钥进入等待删除；等待期内不产生密钥费用，等待期结束后自动永久删除。"
