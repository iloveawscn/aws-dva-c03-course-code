#!/usr/bin/env bash
# 075 收尾清理：删除演示函数、对应日志组与 CloudShell 临时文件
set -euo pipefail

# 1) 删除演示函数（版本、配置随函数一并删除）
aws lambda delete-function --function-name mytestfunction || echo "function already gone"

# 2) 删除本次实验的 CloudWatch 日志组
aws logs delete-log-group --log-group-name /aws/lambda/mytestfunction || echo "log group already gone"

# 3) 清理 CloudShell 工作目录里的临时文件
rm -f payload.json response.json out

# 4) 只读复核：函数列表中不应再有 mytestfunction
aws lambda list-functions --output text --query "Functions[?FunctionName=='mytestfunction'].FunctionName"
echo "cleanup done (no output above means no residue)"
