#!/usr/bin/env bash
# 顶云AWS爱好者 - 清理 CloudWatch Logs 演示日志组（/demo/order-service）
# 用法：bash cleanup.sh [区域]   （默认 ap-northeast-1）
# 行为：幂等删除日志组（日志流与事件随组删除）并只读确认不存在
set -euo pipefail

LOG_GROUP="/demo/order-service"
REGION="${1:-${AWS_DEFAULT_REGION:-ap-northeast-1}}"
export AWS_DEFAULT_REGION="$REGION"

echo "区域：$REGION"
aws logs delete-log-group --log-group-name "$LOG_GROUP" --region "$REGION" 2>/dev/null || true

REMAIN="$(aws logs describe-log-groups --log-group-name-prefix "$LOG_GROUP" --region "$REGION" --query "logGroups[?logGroupName=='$LOG_GROUP'].logGroupName" --output text)"
if [ -n "$REMAIN" ]; then
    echo "错误：日志组 $LOG_GROUP 仍存在，请到控制台确认。" >&2
    exit 1
fi
echo "已确认 $LOG_GROUP 删除完成（日志流与事件随组删除），无存储计费残留。"
