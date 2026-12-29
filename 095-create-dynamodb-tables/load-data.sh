#!/usr/bin/env bash
# 顶云AWS爱好者 - Orders 演示表一键灌数脚本
# 用法：bash load-data.sh [区域]   （默认 ap-northeast-1；参数可覆盖）
# 行为：核对区域 -> 缺表则按需模式建表 -> 空表则批量写入 12 条演示订单 -> 复核计数
set -euo pipefail

TABLE="Orders"
REGION="${1:-${AWS_DEFAULT_REGION:-ap-northeast-1}}"
export AWS_DEFAULT_REGION="$REGION"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ITEMS_FILE="$SCRIPT_DIR/orders-items.json"

if [ ! -f "$ITEMS_FILE" ]; then
    echo "错误：找不到 $ITEMS_FILE，请保持在脚本同目录运行。" >&2
    exit 1
fi

echo "[1/4] 当前区域：$(aws configure get region 2>/dev/null || echo '未设置')"
echo "      本脚本使用区域：$REGION（与控制台保持同区）"

TABLE_STATUS="$(aws dynamodb describe-table --table-name "$TABLE" --region "$REGION" --query 'Table.TableStatus' --output text 2>/dev/null || echo MISSING)"
if [ "$TABLE_STATUS" = "MISSING" ]; then
    echo "[2/4] 表不存在，按需容量模式创建 $TABLE ..."
    aws dynamodb create-table \
        --table-name "$TABLE" \
        --attribute-definitions \
            AttributeName=customer_id,AttributeType=S \
            AttributeName=order_date,AttributeType=S \
        --key-schema \
            AttributeName=customer_id,KeyType=HASH \
            AttributeName=order_date,KeyType=RANGE \
        --billing-mode PAY_PER_REQUEST \
        --region "$REGION" >/dev/null
    aws dynamodb wait table-exists --table-name "$TABLE" --region "$REGION"
    echo "      表已就绪。"
else
    echo "[2/4] 表已存在（状态：$TABLE_STATUS），跳过创建。"
fi

COUNT="$(aws dynamodb scan --table-name "$TABLE" --select COUNT --output text --region "$REGION")"
if [ "${COUNT:-0}" -gt 0 ] 2>/dev/null; then
    echo "[3/4] 表中已有 $COUNT 条数据，跳过写入（脚本可重复执行）。"
else
    echo "[3/4] 批量写入 12 条演示订单 ..."
    aws dynamodb batch-write-item --request-items "file://$ITEMS_FILE" --region "$REGION"
fi

echo "[4/4] 复核：$(aws dynamodb scan --table-name "$TABLE" --select COUNT --output text --region "$REGION") 条订单就绪。"
