#!/usr/bin/env bash
# 顶云AWS爱好者 - 初始化 CloudWatch Logs 演示日志组（/demo/order-service）
# 用法：bash setup-sample-logs.sh [区域]   （默认 ap-northeast-1）
# 行为：幂等清理旧日志组 -> 创建日志组（保留期 7 天）-> 2 条日志流 -> 9 条结构化事件 -> 复核计数
# 事件分布：order-api-1 5 条（INFO/WARN/ERROR）；order-worker-1 4 条（INFO/WARN/ERROR）
set -euo pipefail

LOG_GROUP="/demo/order-service"
REGION="${1:-${AWS_DEFAULT_REGION:-ap-northeast-1}}"
export AWS_DEFAULT_REGION="$REGION"

echo "[1/5] 区域：$REGION；清理同名旧日志组（幂等）"
aws logs delete-log-group --log-group-name "$LOG_GROUP" --region "$REGION" 2>/dev/null || true

echo "[2/5] 创建日志组并设置保留期 7 天"
aws logs create-log-group --log-group-name "$LOG_GROUP" --region "$REGION"
aws logs put-retention-policy --log-group-name "$LOG_GROUP" --retention-in-days 7 --region "$REGION"

echo "[3/5] 创建两条日志流"
aws logs create-log-stream --log-group-name "$LOG_GROUP" --log-stream-name "order-api-1" --region "$REGION"
aws logs create-log-stream --log-group-name "$LOG_GROUP" --log-stream-name "order-worker-1" --region "$REGION"

# 事件时间戳从当前时间前 10 分钟开始，保证查询时「最近 1 小时」时间范围覆盖全部事件
BASE_TS=$(( $(date +%s) * 1000 - 600000 ))

echo "[4/5] 写入 9 条结构化日志事件"
aws logs put-log-events \
  --log-group-name "$LOG_GROUP" \
  --log-stream-name "order-api-1" \
  --log-events \
    timestamp=$((BASE_TS + 0)),message='INFO  service=order-api action=create_order order_id=ORD-3001 customer=cust-ava status=CREATED duration_ms=42' \
    timestamp=$((BASE_TS + 30000)),message='INFO  service=order-api action=payment_authorized order_id=ORD-3001 amount=3999 status=AUTHORIZED duration_ms=118' \
    timestamp=$((BASE_TS + 60000)),message='WARN  service=order-api action=inventory_check order_id=ORD-3002 sku=SKU-204 stock=2 requested=5 action_taken=BACKORDER' \
    timestamp=$((BASE_TS + 90000)),message='ERROR service=order-api action=payment_capture order_id=ORD-3003 error_code=PaymentDeclined message=card declined by issuer retryable=false' \
    timestamp=$((BASE_TS + 120000)),message='INFO  service=order-api action=health_check status=OK' \
  --region "$REGION" >/dev/null

aws logs put-log-events \
  --log-group-name "$LOG_GROUP" \
  --log-stream-name "order-worker-1" \
  --log-events \
    timestamp=$((BASE_TS + 15000)),message='INFO  service=order-worker action=fulfillment_started order_id=ORD-3001 warehouse=TYO-1' \
    timestamp=$((BASE_TS + 45000)),message='ERROR service=order-worker action=shipping_label order_id=ORD-3004 error_code=LabelTimeout message=carrier api timeout retryable=true' \
    timestamp=$((BASE_TS + 75000)),message='WARN  service=order-worker action=queue_depth queue=orders-priority depth=128 threshold=100' \
    timestamp=$((BASE_TS + 105000)),message='INFO  service=order-worker action=fulfillment_completed order_id=ORD-3001 duration_ms=860' \
  --region "$REGION" >/dev/null

echo "[5/5] 复核：应看到 2 条流、9 条事件"
aws logs describe-log-streams \
  --log-group-name "$LOG_GROUP" \
  --query 'logStreams[].logStreamName' \
  --output text \
  --region "$REGION"
COUNT="$(aws logs filter-log-events --log-group-name "$LOG_GROUP" --start-time "$((BASE_TS - 60000))" --query 'length(events)' --output text --region "$REGION")"
echo "事件总数：$COUNT（预期 9）"
if [ "$COUNT" != "9" ]; then
    echo "警告：事件总数不是 9，请检查上传是否完整或稍等几秒重试查询。" >&2
    exit 1
fi
echo "演示日志已就绪：$LOG_GROUP（保留期 7 天）。"
