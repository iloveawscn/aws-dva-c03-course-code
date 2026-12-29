#!/usr/bin/env bash
# 082 收尾清理：删队列 → 删函数（目标/DLQ 配置随函数删除）→ 删日志组 → 只读复核
set -euo pipefail

FN="dest-test"
QUEUE="my-queue"

# 1) 删除 SQS 队列
QURL=$(aws sqs get-queue-url --queue-name "$QUEUE" --output text --query QueueUrl 2>/dev/null || true)
if [ -n "$QURL" ]; then
  aws sqs delete-queue --queue-url "$QURL"
  # QueueDeletedRecently 限制：同名队列约 60 秒内不可重建（无需重建，仅提示）
else
  echo "queue already gone"
fi

# 2) 删除 Lambda 函数（目标与死信队列配置随函数删除）
aws lambda delete-function --function-name "$FN" || echo "function already gone"

# 3) 删除本次实验的 CloudWatch 日志组
aws logs delete-log-group --log-group-name "/aws/lambda/$FN" || echo "log group already gone"

# 4) 清理临时文件
rm -f response.json

# 5) 只读复核：队列与函数均无残留
aws sqs list-queues --queue-name-prefix "$QUEUE" --output text --query "QueueUrls[*]" 2>/dev/null || true
aws lambda list-functions --output text --query "Functions[?FunctionName=='$FN'].FunctionName"
echo "cleanup done (no output above means no residue)"
