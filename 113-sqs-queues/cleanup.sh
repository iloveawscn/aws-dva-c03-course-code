#!/usr/bin/env bash
# 113 收尾清理：取消 my-std 死信队列配置 → 依次删除三只队列 → 只读复核
set -euo pipefail

REGION="${AWS_DEFAULT_REGION:-ap-northeast-1}"

queue_url() {
  aws sqs get-queue-url --queue-name "$1" --region "$REGION" --output text --query QueueUrl 2>/dev/null || true
}

# 1) 取消 my-std 上的死信队列配置（未解除前不能删 my-dlq）
STD_URL=$(queue_url my-std)
if [ -n "${STD_URL:-}" ]; then
  aws sqs set-queue-attributes --queue-url "$STD_URL" \
    --attributes '{"RedrivePolicy":""}' --region "$REGION"
  echo "dlq policy removed from my-std"
fi

# 2) 依次删除 FIFO、标准、死信三只队列
#    注意：删除后 60 秒内不能重建同名队列（QueueDeletedRecently），本实验无需重建
for Q in my-fifo.fifo my-std my-dlq; do
  U=$(queue_url "$Q")
  if [ -n "${U:-}" ]; then
    aws sqs delete-queue --queue-url "$U" --region "$REGION"
    echo "deleted: $Q"
  else
    echo "already gone: $Q"
  fi
done

# 3) 只读复核：三只队列均无残留（无输出即通过）
aws sqs list-queues --region "$REGION" --output text \
  --query "QueueUrls[?contains(@, 'my-std') || contains(@, 'my-fifo') || contains(@, 'my-dlq')]"
echo "cleanup done (no output above means no residue)"
