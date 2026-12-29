#!/usr/bin/env bash
# 126 收尾清理：关闭阶段缓存并确认停止 → 删除 API → 删除 Lambda → 删除日志组 → 删除执行角色 → 只读复核
set -euo pipefail

REGION="${AWS_DEFAULT_REGION:-ap-northeast-1}"
API_NAME="cache-demo-api"
FUNCTION_NAME="cache-demo-function"
LOG_GROUP="/aws/lambda/${FUNCTION_NAME}"
ROLE_NAME="cache-demo-function-role"

# 1) 关缓存并删除 REST API
API_IDS=$(aws apigateway get-rest-apis --region "$REGION" \
  --query "items[?name=='${API_NAME}'].id" --output text 2>/dev/null || true)
for id in $API_IDS; do
  if [ -z "$id" ] || [ "$id" = "None" ]; then
    continue
  fi
  # 1a) 取消阶段缓存（立即停止按小时计费）
  aws apigateway update-stage --rest-api-id "$id" --stage-name prod --region "$REGION" \
    --patch-operations op=replace,path=/cacheClusterEnabled,value=false 2>/dev/null || true
  sleep 5
  # 1b) 轮询缓存状态，直到不再是可用/创建中/删除中
  for i in $(seq 1 30); do
    STATUS=$(aws apigateway get-stage --rest-api-id "$id" --stage-name prod --region "$REGION" \
      --query "cacheClusterStatus" --output text 2>/dev/null || true)
    case "$STATUS" in
      AVAILABLE|CREATE_IN_PROGRESS|DELETE_IN_PROGRESS) sleep 10 ;;
      *) break ;;
    esac
  done
  # 1c) 删除 API（阶段/资源/限流配置随之删除）
  aws apigateway delete-rest-api --rest-api-id "$id" --region "$REGION"
done

# 2) 删除 Lambda 函数与日志组
aws lambda delete-function --function-name "$FUNCTION_NAME" --region "$REGION" 2>/dev/null || echo "function already gone"
aws logs delete-log-group --log-group-name "$LOG_GROUP" --region "$REGION" 2>/dev/null || echo "log group already gone"

# 3) 删除预置角色（先分离基础执行策略）
aws iam detach-role-policy --role-name "$ROLE_NAME" \
  --policy-arn "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole" 2>/dev/null || true
aws iam delete-role --role-name "$ROLE_NAME" 2>/dev/null || echo "role already gone"

# 4) 只读复核（无输出即通过）
aws apigateway get-rest-apis --region "$REGION" --query "items[?name=='${API_NAME}'].name" --output text
aws lambda list-functions --region "$REGION" --query "Functions[?FunctionName=='${FUNCTION_NAME}'].FunctionName" --output text
aws logs describe-log-groups --region "$REGION" --log-group-name-prefix "$LOG_GROUP" --query "logGroups[].logGroupName" --output text
aws iam get-role --role-name "$ROLE_NAME" --query "Role.RoleName" --output text 2>/dev/null || true
echo "cleanup done (no output above means no residue)"
