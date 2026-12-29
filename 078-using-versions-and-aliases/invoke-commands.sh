#!/usr/bin/env bash
# 078 版本与别名：默认调用 / 限定版本调用 / 别名分流（CloudShell 内执行）
set -euo pipefail

FN="myversiontest"

# 1) 清理旧输出
rm -f response.json

# 2) 默认调用：不带后缀，实际执行 $LATEST
aws lambda invoke --function-name "$FN" response.json
cat response.json

# 3) 显式调用 $LATEST：与默认调用结果一致
aws lambda invoke --function-name "$FN:\$LATEST" response.json
cat response.json

# 4) 发布版本 1 后：点名调用版本 1（限定 ARN：函数名:版本号）
aws lambda invoke --function-name "$FN:1" response.json
cat response.json

# 5) 回 $LATEST 改回默认消息并部署后：默认调用返回默认内容，版本 1 不受影响
aws lambda invoke --function-name "$FN" response.json
cat response.json
aws lambda invoke --function-name "$FN:1" response.json
cat response.json

# 6) 发布版本 2 后：分别调用版本 1 与版本 2，得到两段不同输出
aws lambda invoke --function-name "$FN:1" response.json
cat response.json
aws lambda invoke --function-name "$FN:2" response.json
cat response.json

# 7) 创建别名 myapp（版本 1 + 版本 2 各 50%）后：反复调用观察分流
#    控制台创建别名时若无路由配置入口，用命令行补权重：
#    aws lambda create-alias \
#      --function-name "$FN" \
#      --name myapp \
#      --function-version 1 \
#      --routing-config '{"AdditionalVersionWeights": {"2": 0.5}}'
for i in 1 2 3 4 5 6; do
  aws lambda invoke --function-name "$FN:myapp" response.json >/dev/null
  echo "call $i:"; cat response.json; echo
done

# 8) 收尾清理
aws lambda delete-function --function-name "$FN" || echo "function already gone"
aws logs delete-log-group --log-group-name "/aws/lambda/$FN" || echo "log group already gone"
rm -f response.json
echo "cleanup done"
