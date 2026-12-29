#!/usr/bin/env bash
# 顶云AWS爱好者 - CloudFormation CLI 演示命令（创建 -> 变更集更新 -> 删除）
# 用法：bash cfn-cli-commands.sh
# 说明：与课程演示一致；默认区域 ap-northeast-1，堆栈名 hol-cfn-demo-stack。
set -euo pipefail

STACK_NAME="hol-cfn-demo-stack"
CHANGE_SET_NAME="hol-cfn-update-1"
REGION="${AWS_DEFAULT_REGION:-ap-northeast-1}"
TEMPLATE_DIR="$(cd "$(dirname "$0")" && pwd)"
export AWS_DEFAULT_REGION="$REGION"

echo "区域：$REGION"
echo "堆栈：$STACK_NAME"

echo "== 1) validate-template：校验基础模板 =="
aws cloudformation validate-template \
  --template-body "file://$TEMPLATE_DIR/1-ec2-base.yaml" \
  --region "$REGION" >/dev/null

echo "== 2) create-stack：创建堆栈（使用 SSM 参数默认值）=="
aws cloudformation create-stack \
  --stack-name "$STACK_NAME" \
  --template-body "file://$TEMPLATE_DIR/1-ec2-base.yaml" \
  --region "$REGION"
aws cloudformation wait stack-create-complete \
  --stack-name "$STACK_NAME" \
  --region "$REGION"

echo "== 3) describe-stacks：查看输出（InstanceId / PublicIp / SecurityGroupId）=="
aws cloudformation describe-stacks \
  --stack-name "$STACK_NAME" \
  --region "$REGION" \
  --query 'Stacks[0].Outputs' \
  --output table

echo "== 4) create-change-set：用更新模板创建变更集 =="
aws cloudformation create-change-set \
  --stack-name "$STACK_NAME" \
  --change-set-name "$CHANGE_SET_NAME" \
  --template-body "file://$TEMPLATE_DIR/2-ec2-update.yaml" \
  --change-set-type UPDATE \
  --region "$REGION"
aws cloudformation wait change-set-create-complete \
  --stack-name "$STACK_NAME" \
  --change-set-name "$CHANGE_SET_NAME" \
  --region "$REGION"

echo "== 5) describe-change-set：预览变更（预期修改而非替换）=="
aws cloudformation describe-change-set \
  --stack-name "$STACK_NAME" \
  --change-set-name "$CHANGE_SET_NAME" \
  --region "$REGION" \
  --query 'Changes[].ResourceChange.{Action:Action,LogicalResourceId:LogicalResourceId,Replacement:Replacement}' \
  --output table

echo "== 6) execute-change-set：执行更新并等待完成 =="
aws cloudformation execute-change-set \
  --stack-name "$STACK_NAME" \
  --change-set-name "$CHANGE_SET_NAME" \
  --region "$REGION"
aws cloudformation wait stack-update-complete \
  --stack-name "$STACK_NAME" \
  --region "$REGION"

echo "== 7) delete-stack：删除堆栈并等待完成 =="
aws cloudformation delete-stack \
  --stack-name "$STACK_NAME" \
  --region "$REGION"
aws cloudformation wait stack-delete-complete \
  --stack-name "$STACK_NAME" \
  --region "$REGION"

echo "已确认堆栈 $STACK_NAME 创建、更新与删除完成。"
