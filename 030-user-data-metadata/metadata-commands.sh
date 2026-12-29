#!/usr/bin/env bash
# 030 实例元数据命令对照：IMDSv1（直接读）与 IMDSv2（先取令牌再读）
# 用法：在 EC2 Instance Connect 终端中逐条执行（不要整文件 source）
set -euo pipefail

BASE="http://169.254.169.254/latest"

echo "===== IMDSv1（实例允许 V1 时可用）====="
echo "-- instance-id --"
curl -s "${BASE}/meta-data/instance-id"; echo
echo "-- ami-id --"
curl -s "${BASE}/meta-data/ami-id"; echo
echo "-- instance-type --"
curl -s "${BASE}/meta-data/instance-type"; echo
echo "-- placement/availability-zone --"
curl -s "${BASE}/meta-data/placement/availability-zone"; echo
echo "-- 列出 meta-data 下一层字段 --"
curl -s "${BASE}/meta-data/"; echo

echo "===== IMDSv2（默认仅 V2 的实例必须这样读）====="
echo "-- 1) 获取会话令牌 --"
TOKEN=$(curl -s -X PUT "${BASE}/api/token" \
  -H "X-aws-ec2-metadata-token-ttl-seconds: 21600")
echo "TOKEN 长度: ${#TOKEN}"

echo "-- 2) 带令牌读取 instance-id --"
curl -s -H "X-aws-ec2-metadata-token: ${TOKEN}" \
  "${BASE}/meta-data/instance-id"; echo
echo "-- 3) 带令牌读取 ami-id --"
curl -s -H "X-aws-ec2-metadata-token: ${TOKEN}" \
  "${BASE}/meta-data/ami-id"; echo

echo "===== 对照：IMDSv2 实例不带令牌直接读（预期 401）====="
curl -s -o /dev/null -w "HTTP 状态码: %{http_code}\n" \
  "${BASE}/meta-data/instance-type" || true
