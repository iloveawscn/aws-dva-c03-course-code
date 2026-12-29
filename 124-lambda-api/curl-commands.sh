#!/usr/bin/env bash
# 124 验证命令：把 <API_ID> 换成 API Gateway 控制台 Invoke URL 中的 API ID（10 位字母数字）。
set -euo pipefail

API_ID="${API_ID:-<API_ID>}"
REGION="${REGION:-ap-northeast-1}"
STAGE="${STAGE:-prod}"
BASE="https://${API_ID}.execute-api.${REGION}.amazonaws.com/${STAGE}"

# 1) GET：浏览器地址栏也可直接用
curl -i "${BASE}/helloworld?name=Alex&city=Tokyo"
echo
# 2) POST：自定义请求头 day + JSON 请求体 time
curl -i -X POST "${BASE}/helloworld?name=Alex&city=Tokyo" \
  -H "content-type: application/json" \
  -H "day: Saturday" \
  -d '{"time": "morning"}'
