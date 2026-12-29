#!/usr/bin/env bash
# 116 收尾清理：删函数 → 删队列 → 删主题 → 删日志组 → 按需删自动新建的执行角色 → 只读复核
set -euo pipefail

REGION="${AWS_DEFAULT_REGION:-ap-northeast-1}"
FN="my-serverless-function"
QUEUE="my-sqs-queue"
TOPIC="send-notification"
LOG_GROUP="/aws/lambda/$FN"

# 1) 删除 Lambda 函数（SQS 触发器随函数一并删除）
aws lambda delete-function --function-name "$FN" --region "$REGION" || echo "function already gone"

# 2) 删除 SQS 队列（消息随队列删除；60 秒内不可重建同名队列 QueueDeletedRecently）
QURL=$(aws sqs get-queue-url --queue-name "$QUEUE" --region "$REGION" \
  --output text --query QueueUrl 2>/dev/null || true)
if [ -n "${QURL:-}" ]; then
  aws sqs delete-queue --queue-url "$QURL" --region "$REGION"
fi

# 3) 删除 SNS 主题（订阅随主题一并删除）
TARN=$(aws sns list-topics --region "$REGION" \
  --query "Topics[?contains(TopicArn, ':$TOPIC')].TopicArn" --output text 2>/dev/null || true)
if [ -n "${TARN:-}" ]; then
  aws sns delete-topic --topic-arn "$TARN" --region "$REGION"
fi

# 4) 删除函数对应的 CloudWatch 日志组
aws logs delete-log-group --log-group-name "$LOG_GROUP" --region "$REGION" || echo "log group already gone"

# 5) 按需清理创建函数时控制台自动新建的执行角色（录前按当日实际角色名核对，受保护基线角色不动）
for ROLE in $(aws iam list-roles --query "Roles[?contains(RoleName, '$FN')].RoleName" --output text 2>/dev/null || true); do
  for P in $(aws iam list-attached-role-policies --role-name "$ROLE" --query "AttachedPolicies[].PolicyArn" --output text 2>/dev/null || true); do
    aws iam detach-role-policy --role-name "$ROLE" --policy-arn "$P"
  done
  for P in $(aws iam list-role-policies --role-name "$ROLE" --query "PolicyNames[]" --output text 2>/dev/null || true); do
    aws iam delete-role-policy --role-name "$ROLE" --policy-name "$P"
  done
  aws iam delete-role --role-name "$ROLE"
  echo "role deleted: $ROLE"
done

# 6) 只读复核：函数、队列、主题、日志组均无残留（无输出即通过）
aws lambda list-functions --region "$REGION" --output text \
  --query "Functions[?FunctionName=='$FN'].FunctionName"
aws sqs list-queues --region "$REGION" --queue-name-prefix "$QUEUE" --output text --query "QueueUrls[*]" 2>/dev/null || true
aws sns list-topics --region "$REGION" --output text \
  --query "Topics[?contains(TopicArn, ':$TOPIC')].TopicArn"
aws logs describe-log-groups --region "$REGION" --log-group-name-prefix "$LOG_GROUP" \
  --query "logGroups[].logGroupName" --output text
echo "cleanup done (no output above means no residue)"
