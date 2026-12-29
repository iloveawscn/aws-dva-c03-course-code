#!/usr/bin/env bash
# 128 调用示例：带 x-api-key 访问 prod 阶段（占位符；录制画面不执行，避免密钥值入镜）。
set -euo pipefail

API_ID="${API_ID:-<API_ID>}"
API_KEY="${API_KEY:-<API_KEY>}"

curl -i "https://${API_ID}.execute-api.ap-northeast-1.amazonaws.com/prod/hello" \
  -H "x-api-key: ${API_KEY}"
