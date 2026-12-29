#!/usr/bin/env bash
# 078 收尾清理：删除演示函数、别名、版本与日志组（别名与版本随函数删除）
set -euo pipefail

FN="myversiontest"

# 1) 删除函数（版本与别名一并删除）
aws lambda delete-function --function-name "$FN" || echo "function already gone"

# 2) 删除本次实验的 CloudWatch 日志组
aws logs delete-log-group --log-group-name "/aws/lambda/$FN" || echo "log group already gone"

# 3) 清理临时文件
rm -f response.json

# 4) 只读复核：函数与别名均无残留
aws lambda list-functions --output text --query "Functions[?FunctionName=='$FN'].FunctionName"
aws lambda list-aliases --function-name "$FN" --output text --query "Aliases[*].Name" 2>/dev/null || true
echo "cleanup done (no output above means no residue)"
