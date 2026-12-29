#!/usr/bin/env bash
# 120 收尾清理：移除目标并删除规则 → 删除自定义事件总线 → 删除 SQS 队列 → 只读复核
set -euo pipefail

REGION="${AWS_DEFAULT_REGION:-ap-northeast-1}"
RULE="demo-order-rule"
BUS="demo-events-bus"
QUEUE="demo-events-queue"

# 1) 删除规则：先移除目标，再删规则
TIDS=$(aws events list-targets-by-rule --rule "$RULE" --event-bus-name "$BUS" \
  --region "$REGION" --query "Targets[].Id" --output text 2>/dev/null || true)
if [ -n "${TIDS:-}" ]; then
  aws events remove-targets --rule "$RULE" --event-bus-name "$BUS" --ids $TIDS --region "$REGION"
fi
aws events delete-rule --name "$RULE" --event-bus-name "$BUS" --region "$REGION" || echo "rule already gone"

# 2) 删除自定义事件总线（默认事件总线不删）
aws events delete-event-bus --name "$BUS" --region "$REGION" || echo "event bus already gone"

# 3) 删除 SQS 队列（消息随队列删除；60 秒内不可重建同名队列 QueueDeletedRecently）
QURL=$(aws sqs get-queue-url --queue-name "$QUEUE" --region "$REGION" \
  --output text --query QueueUrl 2>/dev/null || true)
if [ -n "${QURL:-}" ]; then
  aws sqs delete-queue --queue-url "$QURL" --region "$REGION"
fi

# 4) 只读复核：自定义总线、规则、队列均无残留（无输出即通过）
aws events list-event-buses --region "$REGION" \
  --query "EventBuses[?Name=='$BUS'].Name" --output text
aws sqs list-queues --region "$REGION" \
  --query "QueueUrls[?contains(@, '$QUEUE')]" --output text
echo "cleanup done (no output above means no residue)"
