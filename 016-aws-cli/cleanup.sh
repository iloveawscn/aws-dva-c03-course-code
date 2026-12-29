#!/usr/bin/env bash
# 顶云AWS爱好者 - 016 安装 AWS CLI 清理脚本
# 用法：bash cleanup.sh [区域]
# 行为：按实例名 hol-cli-install 终止演示实例并等待 terminated 终态；只处理该演示实例。
set -euo pipefail

REGION="${1:-${AWS_DEFAULT_REGION:-ap-northeast-1}}"
INSTANCE_NAME="hol-cli-install"
export AWS_DEFAULT_REGION="$REGION"

echo "区域：$REGION"

INSTANCE_IDS="$(aws ec2 describe-instances \
    --filters "Name=tag:Name,Values=${INSTANCE_NAME}" "Name=instance-state-name,Values=pending,running,stopping,stopped" \
    --query 'Reservations[].Instances[].InstanceId' --output text --region "$REGION" 2>/dev/null || true)"

if [ -z "$INSTANCE_IDS" ] || [ "$INSTANCE_IDS" = "None" ]; then
    echo "未发现运行中的 ${INSTANCE_NAME} 实例，跳过。"
else
    echo "终止实例：$INSTANCE_IDS"
    aws ec2 terminate-instances --instance-ids $INSTANCE_IDS --region "$REGION" >/dev/null
    aws ec2 wait instance-terminated --instance-ids $INSTANCE_IDS --region "$REGION"
    echo "实例已终止。"
fi

echo "复核残留："
LEFT="$(aws ec2 describe-instances \
    --filters "Name=tag:Name,Values=${INSTANCE_NAME}" \
    --query 'Reservations[].Instances[].InstanceId' --output text --region "$REGION" 2>/dev/null || true)"
if [ -n "$LEFT" ] && [ "$LEFT" != "None" ]; then
    echo "警告：仍检测到 ${INSTANCE_NAME} 相关实例：$LEFT（请在控制台确认）" >&2
    exit 1
fi

echo "已确认 ${INSTANCE_NAME} 实例清理完成（实例终止、根卷随实例删除、公有 IP 释放）。"
