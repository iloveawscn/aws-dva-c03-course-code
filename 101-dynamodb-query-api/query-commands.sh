#!/usr/bin/env bash
# 顶云AWS爱好者 - DynamoDB Query API 命令清单
# 前置：bash load-data.sh 已完成（Orders 表，12 条演示订单，区域 ap-northeast-1）
# 主键：分区键 customer_id (String) + 排序键 order_date (String, ISO 8601)
# 数据：ava@example.com 名下有 4 笔订单，适合做分区与范围演示。
set -euo pipefail
TABLE="Orders"
REGION="${AWS_DEFAULT_REGION:-ap-northeast-1}"
export AWS_DEFAULT_REGION="$REGION"

echo "== 0) 计数确认：预期 12 =="
aws dynamodb scan --table-name "$TABLE" --select COUNT --output text --region "$REGION"

echo "== 1) 基础 Query：分区键等值（返回 4 条，ScannedCount = Count = 4）=="
aws dynamodb query --table-name "$TABLE" \
  --key-condition-expression "customer_id = :cid" \
  --expression-attribute-values '{":cid":{"S":"ava@example.com"}}' \
  --region "$REGION"

echo "== 2) 故意跑错的反例：只有排序键条件、没有分区键 -> 报 ValidationException =="
echo "# aws dynamodb query --table-name \"$TABLE\" \\"
echo "#   --key-condition-expression \"order_date BETWEEN :d1 AND :d2\" \\"
echo "#   --expression-attribute-values '{\":d1\":{\"S\":\"2026-01-31\"},\":d2\":{\"S\":\"2026-03-31\"}}'"

echo "== 3) 排序键范围：BETWEEN（返回 2 条，按 order_date 升序）=="
aws dynamodb query --table-name "$TABLE" \
  --key-condition-expression "customer_id = :cid AND order_date BETWEEN :d1 AND :d2" \
  --expression-attribute-values '{":cid":{"S":"ava@example.com"},":d1":{"S":"2026-01-31"},":d2":{"S":"2026-03-31"}}' \
  --region "$REGION"

echo "== 4) 排序键前缀：begins_with（返回 1 条，三月的订单）=="
aws dynamodb query --table-name "$TABLE" \
  --key-condition-expression "customer_id = :cid AND begins_with(order_date, :p)" \
  --expression-attribute-values '{":cid":{"S":"ava@example.com"},":p":{"S":"2026-03"}}' \
  --region "$REGION"

echo "== 5) Query + FilterExpression：ScannedCount=3，Count=1（过滤不省读取容量）=="
aws dynamodb query --table-name "$TABLE" \
  --key-condition-expression "customer_id = :cid AND order_date BETWEEN :d1 AND :d2" \
  --filter-expression "#st = :st" \
  --expression-attribute-names '{"#st":"status"}' \
  --expression-attribute-values '{":cid":{"S":"ava@example.com"},":d1":{"S":"2026-02-13"},":d2":{"S":"2026-04-30"},":st":{"S":"DELIVERED"}}' \
  --region "$REGION"

echo "== 6) 倒序查询：最新订单排最前（最近订单列表的常见写法）=="
aws dynamodb query --table-name "$TABLE" \
  --key-condition-expression "customer_id = :cid" \
  --expression-attribute-values '{":cid":{"S":"ava@example.com"}}' \
  --scan-index-forward false \
  --region "$REGION"

echo "== 7) 清理（本讲收尾）：bash cleanup.sh 删除演示表 =="
