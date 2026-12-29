#!/usr/bin/env bash
# 082 目标与死信队列：异步调用成功/失败载荷，触发目标记录与死信兜底（CloudShell 内执行）
set -euo pipefail

FN="dest-test"

# 1) 清理旧输出
rm -f response.json

# 2) 成功载荷（{"Success":true} 的 base64 编码）：异步调用 → 202
aws lambda invoke \
  --function-name "$FN" \
  --invocation-type Event \
  --payload 'eyJTdWNjZXNzIjp0cnVlfQ==' \
  response.json
# 预期输出 StatusCode: 202；response.json 为空文件（异步无响应）
cat response.json
echo "(empty is expected)"

# 3) 失败载荷（{"Success":false} 的 base64 编码）：函数主动抛异常
aws lambda invoke \
  --function-name "$FN" \
  --invocation-type Event \
  --payload 'eyJTdWNjZXNzIjpmYWxzZX0=' \
  response.json
cat response.json

# 4) 去 SQS 队列页「发送和接收消息 → 轮询消息」查看目标记录：
#    成功记录消息体含 {"Success":true} 与 "Function succeeded"；
#    失败记录消息体含 {"Success":false} 与 "...I am failing!"。
#    配置死信队列后重跑失败载荷并轮询：消息体为原始事件 {"Success":false}。

# 5) 收尾清理
aws sqs delete-queue --queue-url "$(aws sqs get-queue-url --queue-name my-queue --output text --query QueueUrl)" || echo "queue already gone"
aws lambda delete-function --function-name "$FN" || echo "function already gone"
aws logs delete-log-group --log-group-name "/aws/lambda/$FN" || echo "log group already gone"
rm -f response.json
echo "cleanup done"
