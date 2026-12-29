#!/usr/bin/env bash
# 090 收尾清理：删除 SAR 部署的演示栈、目标桶及其对象，并只读复核
set -euo pipefail

STACK_NAME="serverlessrepo-uploader"
BUCKET_PREFIX="my-test-bucket-"

# 1) 删除演示堆栈（连带 Lambda 函数与执行角色）
aws cloudformation delete-stack --stack-name "$STACK_NAME" || echo "stack already gone"

# 2) 等待堆栈删除到终态（异步终态确认）
aws cloudformation wait stack-delete-complete --stack-name "$STACK_NAME" || true

# 3) 清空并删除目标桶（桶不随栈删除，必须单独清理）
BUCKET=$(aws s3api list-buckets --query "Buckets[?starts_with(Name, '$BUCKET_PREFIX')].Name" --output text | head -n1)
if [ -n "${BUCKET:-}" ]; then
  aws s3 rm "s3://$BUCKET" --recursive
  aws s3api delete-bucket --bucket "$BUCKET" --region "${AWS_DEFAULT_REGION:-ap-northeast-1}"
fi

# 4) 只读复核：栈列表 / 函数列表 / 桶列表无残留
aws cloudformation list-stacks --stack-status-filter CREATE_COMPLETE UPDATE_COMPLETE \
  --query "StackSummaries[?starts_with(StackName,'$STACK_NAME')].StackName" --output text
aws lambda list-functions --output text \
  --query "Functions[?starts_with(FunctionName,'$STACK_NAME-')].FunctionName"
aws s3api list-buckets --query "Buckets[?starts_with(Name, '$BUCKET_PREFIX')].Name" --output text

echo "cleanup done (no output above means no residue)"
