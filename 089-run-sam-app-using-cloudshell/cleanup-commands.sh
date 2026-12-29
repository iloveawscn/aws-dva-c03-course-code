#!/usr/bin/env bash
# 089 收尾清理：删应用栈 → 删 SAM 托管栈 → 清空并删制品桶 → 删 Lambda 日志组
set -euo pipefail

# 1) 删除应用栈（2026 控制台删除需键入栈名；命令行直接删）
aws cloudformation delete-stack --stack-name sam-app || echo "sam-app stack already gone"
aws cloudformation wait stack-delete-complete --stack-name sam-app || true

# 2) 删除 SAM CLI 托管默认栈
aws cloudformation delete-stack --stack-name sam-cli-managed-default || echo "managed stack already gone"
aws cloudformation wait stack-delete-complete --stack-name sam-cli-managed-default || true

# 3) 清空并删除托管制品桶（版本化桶必须先删全部版本与删除标记）
for BUCKET in $(aws s3api list-buckets --output text --query "Buckets[].Name" | grep '^sam-cli-managed-default-'); do
  echo "emptying $BUCKET"
  aws s3api list-object-versions --bucket "$BUCKET" --output text \
    --query "Versions[].{Key:Key,VersionId:VersionId}" \
    | while read -r KEY VID; do
        aws s3api delete-object --bucket "$BUCKET" --key "$KEY" --version-id "$VID"
      done
  aws s3api list-object-versions --bucket "$BUCKET" --output text \
    --query "DeleteMarkers[].{Key:Key,VersionId:VersionId}" \
    | while read -r KEY VID; do
        aws s3api delete-object --bucket "$BUCKET" --key "$KEY" --version-id "$VID"
      done
  aws s3 rb "s3://$BUCKET" || true
done

# 4) 删除 Lambda 函数产生的 CloudWatch 日志组（栈删除不会带掉）
aws logs delete-log-group \
  --log-group-name "/aws/lambda/sam-app-HelloWorldFunction" \
  2>/dev/null || \
aws logs describe-log-groups --output text \
  --query "logGroups[?starts_with(logGroupName, '/aws/lambda/sam-app-HelloWorldFunction')].logGroupName" \
  | while read -r LG; do aws logs delete-log-group --log-group-name "$LG"; done || true

# 5) 只读复核：栈、桶、函数均无残留
aws cloudformation list-stacks --output text \
  --query "StackSummaries[?starts_with(StackName, 'sam') && StackStatus!='DELETE_COMPLETE'].StackName"
aws s3api list-buckets --output text --query "Buckets[].Name" | grep '^sam-cli-managed-default-' || echo "no managed bucket left"
echo "cleanup done"
