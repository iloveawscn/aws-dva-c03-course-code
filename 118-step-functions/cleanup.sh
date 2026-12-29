#!/usr/bin/env bash
# 118 收尾清理：删除状态机 demo-workflow；如创建时新建了执行角色则一并清理；只读复核
set -euo pipefail

REGION="${AWS_DEFAULT_REGION:-ap-northeast-1}"
SM="demo-workflow"

# 1) 删除状态机（执行历史随状态机一并删除）
ARN=$(aws stepfunctions list-state-machines --region "$REGION" \
  --query "stateMachines[?name=='$SM'].stateMachineArn" --output text 2>/dev/null || true)
if [ -n "${ARN:-}" ]; then
  aws stepfunctions delete-state-machine --state-machine-arn "$ARN" --region "$REGION"
  echo "state machine deleted: $SM"
else
  echo "state machine already gone: $SM"
fi

# 2) 若创建时让控制台新建了执行角色，删除名称包含 demo-workflow 的角色（先解除策略再删角色）
for ROLE in $(aws iam list-roles --query "Roles[?contains(RoleName, '$SM')].RoleName" --output text 2>/dev/null || true); do
  for P in $(aws iam list-attached-role-policies --role-name "$ROLE" --query "AttachedPolicies[].PolicyArn" --output text 2>/dev/null || true); do
    aws iam detach-role-policy --role-name "$ROLE" --policy-arn "$P"
  done
  for P in $(aws iam list-role-policies --role-name "$ROLE" --query "PolicyNames[]" --output text 2>/dev/null || true); do
    aws iam delete-role-policy --role-name "$ROLE" --policy-name "$P"
  done
  aws iam delete-role --role-name "$ROLE"
  echo "role deleted: $ROLE"
done

# 3) 只读复核：状态机列表与角色列表无残留（无输出即通过）
aws stepfunctions list-state-machines --region "$REGION" \
  --query "stateMachines[?name=='$SM'].name" --output text
aws iam list-roles --query "Roles[?contains(RoleName, '$SM')].RoleName" --output text 2>/dev/null || true
echo "cleanup done (no output above means no residue)"
