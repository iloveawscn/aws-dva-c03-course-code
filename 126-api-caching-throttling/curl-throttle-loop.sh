#!/usr/bin/env bash
# 126 限流验证：阶段 rate=1 / burst=2 时快速连发 10 次，观察 200 之后出现 429。
set -euo pipefail

API_ID="${API_ID:-<API_ID>}"
URL="https://${API_ID}.execute-api.ap-northeast-1.amazonaws.com/prod/time"

for i in $(seq 1 10); do
  curl -s -o /dev/null -w "%{http_code}\n" "$URL"
done
