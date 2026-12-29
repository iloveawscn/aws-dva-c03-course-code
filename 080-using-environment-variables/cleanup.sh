#!/usr/bin/env bash
# 080 收尾清理：删除演示函数 → KMS 计划密钥删除（最短 7 天）→ 删日志组
# 顺序重要：先删函数（解除对密钥的依赖），再计划删除密钥。
set -euo pipefail

FN="environmentvartest"
KEY_ALIAS="alias/my-env-key-test"

# 1) 删除 Lambda 函数（环境变量、代码、配置一并删除）
aws lambda delete-function --function-name "$FN" || echo "function already gone"

# 2) 找到密钥 ID 并计划删除（等待期最短 7 天；等待期内不计费、可随时取消）
KEY_ID=$(aws kms list-aliases --output text --query "Aliases[?AliasName=='$KEY_ALIAS'].TargetKeyId" | tr -d '[:space:]')
if [ -n "$KEY_ID" ]; then
  aws kms schedule-key-deletion --key-id "$KEY_ID" --pending-window-in-days 7
else
  echo "key alias not found (maybe already scheduled)"
fi

# 3) 删除本次实验的 CloudWatch 日志组
aws logs delete-log-group --log-group-name "/aws/lambda/$FN" || echo "log group already gone"

# 4) 只读复核：函数与密钥状态
aws lambda list-functions --output text --query "Functions[?FunctionName=='$FN'].FunctionName"
aws kms describe-key --key-id "$KEY_ALIAS" --output text --query "KeyMetadata.KeyState" 2>/dev/null || true
echo "cleanup done (function list empty above; key state PendingDeletion is expected)"
