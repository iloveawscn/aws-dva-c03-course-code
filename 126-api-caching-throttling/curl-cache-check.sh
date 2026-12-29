#!/usr/bin/env bash
# 126 缓存命中验证：连续两次 GET，比较 generatedAt 是否相同；把 <API_ID> 换成控制台调用 URL 里的 API ID。
set -euo pipefail

API_ID="${API_ID:-<API_ID>}"
URL="https://${API_ID}.execute-api.ap-northeast-1.amazonaws.com/prod/time"

echo "== first =="
curl -s "$URL"
echo
sleep 2
echo "== second (within TTL 60s, expect same generatedAt) =="
curl -s "$URL"
echo
