#!/usr/bin/env bash
# 顶云AWS爱好者 - 清理演示桶（先清空对象，再删桶）
# 用法：bash cleanup.sh <存储桶名称>
# 安全保护：只处理 hol-kms-demo- 前缀的演示桶，避免误删账号既有桶。
set -euo pipefail

BUCKET="${1:-}"
if [ -z "$BUCKET" ]; then
    echo "用法：bash cleanup.sh <存储桶名称>" >&2
    exit 1
fi

case "$BUCKET" in
    hol-kms-demo-*) ;;
    *)
        echo "拒绝：cleanup.sh 只清理 hol-kms-demo- 前缀的演示桶（收到：$BUCKET）。" >&2
        exit 1
        ;;
esac

REGION="${AWS_DEFAULT_REGION:-ap-northeast-1}"
export AWS_DEFAULT_REGION="$REGION"

echo "区域：$REGION"
echo "清空演示桶对象：s3://$BUCKET"
aws s3 rm "s3://$BUCKET" --recursive --region "$REGION" || true
echo "删除演示桶：$BUCKET"
aws s3 rb "s3://$BUCKET" --region "$REGION"
echo "已确认 $BUCKET 清理完成（对象与桶策略随桶删除）。"
