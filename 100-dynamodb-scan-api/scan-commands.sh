#!/usr/bin/env bash
# 顶云AWS爱好者 - DynamoDB Scan API 命令清单
# 前置：bash load-data.sh 已完成（Orders 表，12 条演示订单，区域 ap-northeast-1）
# 提示：先 aws configure get region 核对区域，再逐条执行。
set -euo pipefail
TABLE="Orders"
REGION="${AWS_DEFAULT_REGION:-ap-northeast-1}"
export AWS_DEFAULT_REGION="$REGION"

echo "== 0) 计数确认：预期 12 =="
aws dynamodb scan --table-name "$TABLE" --select COUNT --output text --region "$REGION"

echo "== 1) 最朴素的 Scan：只给表名（ScannedCount = Count = 12）=="
aws dynamodb scan --table-name "$TABLE" --region "$REGION"

echo "== 2) FilterExpression：读完再过滤（Count=4，ScannedCount 仍为 12）=="
aws dynamodb scan --table-name "$TABLE" \
  --filter-expression "#st = :st" \
  --expression-attribute-names '{"#st":"status"}' \
  --expression-attribute-values '{":st":{"S":"SHIPPED"}}' \
  --region "$REGION"

echo "== 3) 数值条件过滤（Count=4，ScannedCount 仍为 12）=="
aws dynamodb scan --table-name "$TABLE" \
  --filter-expression "price > :p" \
  --expression-attribute-values '{":p":{"N":"1000"}}' \
  --region "$REGION"

echo "== 4) ProjectionExpression：只返回部分属性（不省读取容量）=="
aws dynamodb scan --table-name "$TABLE" \
  --projection-expression "category, price" \
  --region "$REGION"

echo "== 5) 投影部分条目才有的属性：缺失返回空，不报错（brand 仅 2 条有值）=="
aws dynamodb scan --table-name "$TABLE" \
  --projection-expression "brand" \
  --region "$REGION"

echo "== 6) page-size：控制 CLI 每次拉取条数（12 条分 3 批返回，读取总量不变）=="
aws dynamodb scan --table-name "$TABLE" --page-size 5 --region "$REGION"

echo "== 7) max-items：限制最终返回条数，末尾出现 NextToken =="
aws dynamodb scan --table-name "$TABLE" --max-items 5 --region "$REGION"

echo "== 8) starting-token：把上一步输出的 NextToken 填入 <NEXT_TOKEN> 续读剩余 7 条 =="
echo "# aws dynamodb scan --table-name \"$TABLE\" --starting-token \"<NEXT_TOKEN>\" --region \"$REGION\""

echo "== 9) 清理（可选）：bash cleanup.sh 删除演示表 =="
