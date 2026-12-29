#!/usr/bin/env bash
# 037 压测脚本：向 ALB DNS 并发发起 200 个请求，等待全部结束。
# 用法：bash generate-load.sh <ALB-DNS> [轮数，默认 1]
# 示例：bash generate-load.sh hol-asg-alb-123456789.ap-northeast-1.elb.amazonaws.com 3
set -euo pipefail

ALB_DNS="${1:?请传入 ALB DNS 名称（不要带 http://）}"
ROUNDS="${2:-1}"

for r in $(seq 1 "${ROUNDS}"); do
  echo "round ${r}/${ROUNDS}: 200 concurrent requests -> http://${ALB_DNS}/"
  for i in {1..200}; do
    curl -s "http://${ALB_DNS}/" > /dev/null &
  done
  wait
  echo "round ${r} done"
done
