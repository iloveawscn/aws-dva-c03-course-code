#!/usr/bin/env bash
# 顶云AWS爱好者 - 清理 S3 事件通知演示资源
# 用法：bash cleanup.sh <存储桶名称>
# 清理顺序：SQS 队列 -> SNS 主题（订阅随主题删除）-> 清空并删除 S3 演示桶
# 安全保护：只清理 hol-s3-events- 前缀的演示桶，避免误删账号既有存储桶。
set -euo pipefail

BUCKET="${1:-}"
if [ -z "$BUCKET" ]; then
    echo "用法：bash cleanup.sh <存储桶名称>" >&2
    exit 1
fi

case "$BUCKET" in
    hol-s3-events-*) ;;
    *)
        echo "拒绝：cleanup.sh 只清理 hol-s3-events- 前缀的演示桶（收到：$BUCKET）。" >&2
        exit 1
        ;;
esac

REGION="${AWS_DEFAULT_REGION:-ap-northeast-1}"
QUEUE_NAME="hol-demo-s3-events-q"
TOPIC_NAME="hol-demo-s3-events"
export AWS_DEFAULT_REGION="$REGION"

echo "区域：$REGION"

echo "1) 删除 SQS 队列：$QUEUE_NAME"
QUEUE_URL="$(aws sqs get-queue-url --queue-name "$QUEUE_NAME" --region "$REGION" --query 'QueueUrl' --output text 2>/dev/null || true)"
if [ -n "$QUEUE_URL" ] && [ "$QUEUE_URL" != "None" ]; then
    aws sqs delete-queue --queue-url "$QUEUE_URL" --region "$REGION"
    echo "   队列已删除。"
else
    echo "   队列不存在，跳过。"
fi

echo "2) 删除 SNS 主题：$TOPIC_NAME（订阅随主题删除）"
TOPIC_ARN="$(aws sns list-topics --region "$REGION" --query "Topics[?ends_with(TopicArn, ':${TOPIC_NAME}')].TopicArn | [0]" --output text 2>/dev/null || true)"
if [ -n "$TOPIC_ARN" ] && [ "$TOPIC_ARN" != "None" ]; then
    aws sns delete-topic --topic-arn "$TOPIC_ARN" --region "$REGION"
    echo "   主题已删除。"
else
    echo "   主题不存在，跳过。"
fi

echo "3) 清空并删除演示桶：$BUCKET"
aws s3 rm "s3://$BUCKET" --recursive --region "$REGION" || true
aws s3 rb "s3://$BUCKET" --region "$REGION"
echo "已确认演示资源清理完成（SQS 队列、SNS 主题与订阅、S3 对象与桶）。"
