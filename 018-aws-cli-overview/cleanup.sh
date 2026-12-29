#!/usr/bin/env bash
# 顶云AWS爱好者 - 018 AWS CLI 使用概览清理脚本
# 用法：bash cleanup.sh [区域] [存储桶名称]
# 行为：
#   1) 清空并删除演示 S3 桶（只接受 hol-demo-cli-s3- 前缀；默认按当天日期推导）；
#   2) 终止演示实例 hol-cli-overview 并等待 terminated 终态。
# 安全保护：桶名必须匹配 hol-demo-cli-s3- 前缀；实例只处理 Name=hol-cli-overview。
set -euo pipefail

REGION="${1:-${AWS_DEFAULT_REGION:-ap-northeast-1}}"
BUCKET="${2:-hol-demo-cli-s3-$(date +%Y%m%d)}"
INSTANCE_NAME="hol-cli-overview"
export AWS_DEFAULT_REGION="$REGION"

case "$BUCKET" in
    hol-demo-cli-s3-*) ;;
    *)
        echo "拒绝：cleanup.sh 只清理 hol-demo-cli-s3- 前缀的演示桶（收到：$BUCKET）。" >&2
        exit 1
        ;;
esac

echo "区域：$REGION"

echo "1) 清空并删除演示桶：$BUCKET"
if aws s3api head-bucket --bucket "$BUCKET" 2>/dev/null; then
    aws s3 rm "s3://$BUCKET" --recursive --region "$REGION" || true
    aws s3 rb "s3://$BUCKET" --region "$REGION"
    echo "   演示桶已删除。"
else
    echo "   演示桶不存在，跳过。"
fi

echo "2) 终止演示实例：$INSTANCE_NAME"
INSTANCE_IDS="$(aws ec2 describe-instances \
    --filters "Name=tag:Name,Values=${INSTANCE_NAME}" "Name=instance-state-name,Values=pending,running,stopping,stopped" \
    --query 'Reservations[].Instances[].InstanceId' --output text --region "$REGION" 2>/dev/null || true)"
if [ -z "$INSTANCE_IDS" ] || [ "$INSTANCE_IDS" = "None" ]; then
    echo "   未发现运行中的 ${INSTANCE_NAME} 实例，跳过。"
else
    aws ec2 terminate-instances --instance-ids $INSTANCE_IDS --region "$REGION" >/dev/null
    aws ec2 wait instance-terminated --instance-ids $INSTANCE_IDS --region "$REGION"
    echo "   实例已终止。"
fi

echo "已确认演示桶 ${BUCKET} 与实例 ${INSTANCE_NAME} 清理完成；hol-cli-overview-role 零费用，可保留复用。"
