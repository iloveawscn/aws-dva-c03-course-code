#!/usr/bin/env bash
# 129 收尾清理：删表 → 删 API → 删 Lambda → 删日志组 → 分离并删除角色 → 删除策略 → 只读复核
set -euo pipefail

REGION="${AWS_DEFAULT_REGION:-ap-northeast-1}"
TABLE_NAME="lambda-apigateway"
API_NAME="DynamoDBOperations"
FUNCTION_NAME="LambdaFunctionOverHttps"
LOG_GROUP="/aws/lambda/${FUNCTION_NAME}"
ROLE_NAME="lambda-apigateway-role"
POLICY_NAME="lambda-apigateway-policy"

# 1) 删除 DynamoDB 表并等待消失
aws dynamodb delete-table --table-name "$TABLE_NAME" --region "$REGION" 2>/dev/null || echo "table already gone"
for i in $(seq 1 30); do
  if ! aws dynamodb describe-table --table-name "$TABLE_NAME" --region "$REGION" >/dev/null 2>&1; then
    break
  fi
  sleep 5
done

# 2) 删除 REST API（资源与方法随 API 删除）
API_IDS=$(aws apigateway get-rest-apis --region "$REGION" \
  --query "items[?name=='${API_NAME}'].id" --output text 2>/dev/null || true)
for id in $API_IDS; do
  if [ -n "$id" ] && [ "$id" != "None" ]; then
    aws apigateway delete-rest-api --rest-api-id "$id" --region "$REGION"
  fi
done

# 3) 删除 Lambda 函数与日志组
aws lambda delete-function --function-name "$FUNCTION_NAME" --region "$REGION" 2>/dev/null || echo "function already gone"
aws logs delete-log-group --log-group-name "$LOG_GROUP" --region "$REGION" 2>/dev/null || echo "log group already gone"

# 4) 分离策略并删除角色，再删除客户托管策略
POLICY_ARN=$(aws iam list-policies --scope Local --query "Policies[?PolicyName=='${POLICY_NAME}'].Arn" --output text 2>/dev/null || true)
if [ -n "${POLICY_ARN:-}" ] && [ "$POLICY_ARN" != "None" ]; then
  aws iam detach-role-policy --role-name "$ROLE_NAME" --policy-arn "$POLICY_ARN" 2>/dev/null || true
fi
aws iam delete-role --role-name "$ROLE_NAME" 2>/dev/null || echo "role already gone"
if [ -n "${POLICY_ARN:-}" ] && [ "$POLICY_ARN" != "None" ]; then
  aws iam delete-policy --policy-arn "$POLICY_ARN" 2>/dev/null || echo "policy already gone"
fi

# 5) 只读复核（无输出即通过）
aws dynamodb describe-table --table-name "$TABLE_NAME" --region "$REGION" >/dev/null 2>&1 && echo "table still exists" || true
aws apigateway get-rest-apis --region "$REGION" --query "items[?name=='${API_NAME}'].name" --output text
aws lambda list-functions --region "$REGION" --query "Functions[?FunctionName=='${FUNCTION_NAME}'].FunctionName" --output text
aws logs describe-log-groups --region "$REGION" --log-group-name-prefix "$LOG_GROUP" --query "logGroups[].logGroupName" --output text
aws iam get-role --role-name "$ROLE_NAME" --query "Role.RoleName" --output text 2>/dev/null || true
aws iam list-policies --scope Local --query "Policies[?PolicyName=='${POLICY_NAME}'].PolicyName" --output text
echo "cleanup done (no output above means no residue)"
