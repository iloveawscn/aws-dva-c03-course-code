#!/usr/bin/env bash
# 顶云AWS爱好者 - OrdersIndexLab 演示表清理脚本
# 用法：bash cleanup.sh [区域]
# 行为：删除演示表并等待删除完成；本地/全局索引随表删除，按需模式删表即停费。
set -euo pipefail

TABLE="OrdersIndexLab"
REGION="${1:-${AWS_DEFAULT_REGION:-ap-northeast-1}}"
export AWS_DEFAULT_REGION="$REGION"

echo "区域：$REGION"
aws dynamodb delete-table --table-name "$TABLE" --region "$REGION" >/dev/null
aws dynamodb wait table-not-exists --table-name "$TABLE" --region "$REGION"
echo "已确认 $TABLE 表删除完成（本地索引与全局索引随表删除），无残留计费资源。"
