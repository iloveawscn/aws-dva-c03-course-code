#!/usr/bin/env bash
# 顶云AWS爱好者 - 清理 Secrets Manager 演示密钥
# 用法：bash cleanup.sh [密钥名称，默认 hol/demo/app-db]
# 行为：幂等强制删除（--force-delete-without-recovery），跳过恢复窗口立即彻底删除
# 安全保护：只处理 hol/demo/ 前缀的演示密钥，不触碰账号其他密钥。
set -euo pipefail

SECRET_ID="${1:-hol/demo/app-db}"
REGION="${AWS_DEFAULT_REGION:-ap-northeast-1}"
export AWS_DEFAULT_REGION="$REGION"

case "$SECRET_ID" in
    hol/demo/*) ;;
    *)
        echo "拒绝：cleanup.sh 只清理 hol/demo/ 前缀的演示密钥（收到：$SECRET_ID）。" >&2
        exit 1
        ;;
esac

echo "区域：$REGION"
echo "演示密钥：$SECRET_ID"

if ! aws secretsmanager describe-secret --secret-id "$SECRET_ID" --region "$REGION" >/dev/null 2>&1; then
    echo "密钥不存在或已删除，无需清理。"
    exit 0
fi

echo "强制删除演示密钥（跳过恢复窗口，立即永久删除）"
aws secretsmanager delete-secret \
  --secret-id "$SECRET_ID" \
  --force-delete-without-recovery \
  --region "$REGION"

if aws secretsmanager describe-secret --secret-id "$SECRET_ID" --region "$REGION" >/dev/null 2>&1; then
    echo "错误：密钥仍可查询，请到控制台确认。" >&2
    exit 1
fi
echo "已确认 $SECRET_ID 彻底删除，无残留计费项。"
