#!/usr/bin/env bash
# 124 收尾清理：删除 REST API → 删除 Lambda 函数 → 删除日志组 → 清理自动新建执行角色 → 只读复核
set -euo pipefail

REGION="${AWS_DEFAULT_REGION:-ap-northeast-1}"
API_NAME="greeting-api"
FUNCTION_NAME="greeting-function"
LOG_GROUP="/aws/lambda/${FUNCTION_NAME}"
ROLE_PREFIX="${FUNCTION_NAME}-role"

# 1) 删除 REST API（按名称查找 API ID）
API_IDS=$(aws apigateway get-rest-apis --region "$REGION" \
  --query "items[?name=='${API_NAME}'].id" --output text 2>/dev/null || true)
for id in $API_IDS; do
  if [ -n "$id" ] && [ "$id" != "None" ]; then
    aws apigateway delete-rest-api --rest-api-id "$id" --region "$REGION"
  fi
done

# 2) 删除 Lambda 函数
aws lambda delete-function --function-name "$FUNCTION_NAME" --region "$REGION" 2>/dev/null || echo "function already gone"

# 3) 删除 CloudWatch 日志组
aws logs delete-log-group --log-group-name "$LOG_GROUP" --region "$REGION" 2>/dev/null || echo "log group already gone"

# 4) 清理创建函数时自动新建的执行角色（仅匹配 greeting-function-role 前缀）
ROLES=$(aws iam list-roles --query "Roles[?starts_with(RoleName, '${ROLE_PREFIX}')].RoleName" --output text 2>/dev/null || true)
for role in $ROLES; do
  if [ -n "$role" ] && [ "$role" != "None" ]; then
    aws iam detach-role-policy --role-name "$role" --policy-arn "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole" 2>/dev/null || true
    aws iam delete-role --role-name "$role"
  fi
done

# 5) 只读复核（无输出即通过）
aws apigateway get-rest-apis --region "$REGION" --query "items[?name=='${API_NAME}'].name" --output text
aws lambda list-functions --region "$REGION" --query "Functions[?FunctionName=='${FUNCTION_NAME}'].FunctionName" --output text
aws logs describe-log-groups --region "$REGION" --log-group-name-prefix "$LOG_GROUP" --query "logGroups[].logGroupName" --output text
echo "cleanup done (no output above means no residue)"
