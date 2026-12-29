#!/usr/bin/env bash
# 075 调用函数：同步 / 无载荷 / 异步三种调用命令（CloudShell 内执行）
set -euo pipefail

# 1) 创建测试载荷（内容与 payload.json 一致）
cat > payload.json <<'EOF'
{
    "key1": "value1",
    "key2": "value2"
}
EOF

# 2) 清理旧输出，保持输出文件干净
rm -f response.json out

# 3) 同步调用：fileb:// 从文件读载荷；原始 JSON 不需要手动 base64 编码
aws lambda invoke \
  --function-name mytestfunction \
  --payload fileb://payload.json \
  response.json

# 4) 查看同步调用的响应（应包含 Hello from Lambda!）
cat response.json

# 5) 不带载荷的同步调用：输出文件改为 out，返回内容不变
aws lambda invoke \
  --function-name mytestfunction \
  out

cat out

# 6) 异步调用：只代表事件受理（返回 202），response.json 会被写为空文件
aws lambda invoke \
  --function-name mytestfunction \
  --invocation-type Event \
  --payload fileb://payload.json \
  response.json

# 7) 异步调用没有函数响应：输出文件为空，函数结果去 CloudWatch 日志确认
cat response.json
echo "(empty is expected for async invocation)"
