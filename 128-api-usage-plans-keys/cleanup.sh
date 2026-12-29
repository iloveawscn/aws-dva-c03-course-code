#!/usr/bin/env bash
# 128 收尾清理：删使用计划 → 删 API 密钥 → 删 API → 删 Lambda → 删日志组 → 删执行角色 → 只读复核
set -euo pipefail

REGION="${AWS_DEFAULT_REGION:-ap-northeast-1}"
API_NAME="usage-demo-api"
FUNCTION_NAME="usage-demo-function"
LOG_GROUP="/aws/lambda/${FUNCTION_NAME}"
ROLE_NAME="usage-demo-function-role"

# 1) 删除使用计划（先删计划，解除与密钥/阶段的关联）
for PLAN in basic-plan platinum-plan; do
  PLAN_IDS=$(aws apigateway get-usage-plans --region "$REGION" \
    --query "items[?name=='${PLAN}'].id" --output text 2>/dev/null || true)
  for id in $PLAN_IDS; do
    if [ -n "$id" ] && [ "$id" != "None" ]; then
      aws apigateway delete-usage-plan --usage-plan-id "$id" --region "$REGION"
    fi
  done
done

# 2) 删除 API 密钥
for KEY in demo-customer-a demo-customer-b; do
  KEY_IDS=$(aws apigateway get-api-keys --name-query "$KEY" --include-values --region "$REGION" \
    --query "items[?name=='${KEY}'].id" --output text 2>/dev/null || true)
  for id in $KEY_IDS; do
    if [ -n "$id" ] && [ "$id" != "None" ]; then
      aws apigateway delete-api-key --api-key "$id" --region "$REGION"
    fi
  done
done

# 3) 删除 REST API（prod 与 platinum 两个阶段随 API 删除）
API_IDS=$(aws apigateway get-rest-apis --region "$REGION" \
  --query "items[?name=='${API_NAME}'].id" --output text 2>/dev/null || true)
for id in $API_IDS; do
  if [ -n "$id" ] && [ "$id" != "None" ]; then
    aws apigateway delete-rest-api --rest-api-id "$id" --region "$REGION"
  fi
done

# 4) 删除 Lambda 函数、日志组与执行角色
aws lambda delete-function --function-name "$FUNCTION_NAME" --region "$REGION" 2>/dev/null || echo "function already gone"
aws logs delete-log-group --log-group-name "$LOG_GROUP" --region "$REGION" 2>/dev/null || echo "log group already gone"
aws iam detach-role-policy --role-name "$ROLE_NAME" \
  --policy-arn "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole" 2>/dev/null || true
aws iam delete-role --role-name "$ROLE_NAME" 2>/dev/null || echo "role already gone"

# 5) 只读复核（无输出即通过）
aws apigateway get-usage-plans --region "$REGION" --query "items[?name=='basic-plan'||name=='platinum-plan'].name" --output text
aws apigateway get-api-keys --name-query demo-customer --region "$REGION" --query "items[].name" --output text
aws apigateway get-rest-apis --region "$REGION" --query "items[?name=='${API_NAME}'].name" --output text
aws lambda list-functions --region "$REGION" --query "Functions[?FunctionName=='${FUNCTION_NAME}'].FunctionName" --output text
aws logs describe-log-groups --region "$REGION" --log-group-name-prefix "$LOG_GROUP" --query "logGroups[].logGroupName" --output text
echo "cleanup done (no output above means no residue)"
