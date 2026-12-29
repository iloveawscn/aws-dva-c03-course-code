#!/usr/bin/env bash
# 顶云AWS爱好者 - OrdersIndexLab 演示表一键灌数脚本
# 用法：bash load-data.sh [区域]   （默认 ap-northeast-1；参数可覆盖）
# 前置：已按本讲步骤在控制台创建 OrdersIndexLab（customer_id + order_date，含本地索引）
# 行为：核对区域 -> 校验表存在 -> 空表则批量写入 12 条演示订单 -> 复核计数
set -euo pipefail

TABLE="OrdersIndexLab"
REGION="${1:-${AWS_DEFAULT_REGION:-ap-northeast-1}}"
export AWS_DEFAULT_REGION="$REGION"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ITEMS_FILE="$SCRIPT_DIR/orders-index-items.json"

if [ ! -f "$ITEMS_FILE" ]; then
    echo "错误：找不到 $ITEMS_FILE，请保持在脚本同目录运行。" >&2
    exit 1
fi

echo "[1/4] 当前区域：$(aws configure get region 2>/dev/null || echo '未设置')"
echo "      本脚本使用区域：$REGION（与控制台保持同区）"

TABLE_STATUS="$(aws dynamodb describe-table --table-name "$TABLE" --region "$REGION" --query 'Table.TableStatus' --output text 2>/dev/null || echo MISSING)"
if [ "$TABLE_STATUS" = "MISSING" ]; then
    echo "错误：未找到 $TABLE 表。请先在控制台按本讲步骤创建 OrdersIndexLab（含本地索引 customer-total-amount-index）。" >&2
    exit 1
fi
echo "[2/4] 表已存在（状态：$TABLE_STATUS）。"

COUNT="$(aws dynamodb scan --table-name "$TABLE" --select COUNT --output text --region "$REGION")"
if [ "${COUNT:-0}" -gt 0 ] 2>/dev/null; then
    echo "[3/4] 表中已有 $COUNT 条数据，跳过写入（脚本可重复执行）。"
else
    echo "[3/4] 批量写入 12 条演示订单 ..."
    aws dynamodb batch-write-item --request-items "file://$ITEMS_FILE" --region "$REGION"
fi

echo "[4/4] 复核：$(aws dynamodb scan --table-name "$TABLE" --select COUNT --output text --region "$REGION") 条订单就绪。"
