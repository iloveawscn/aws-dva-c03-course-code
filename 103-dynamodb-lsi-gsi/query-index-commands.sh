#!/usr/bin/env bash
# 顶云AWS爱好者 - OrdersIndexLab LSI / GSI 查询命令清单
# 前置：bash load-data.sh 已完成（12 条演示订单，区域 ap-northeast-1）
# 键设计：基表 customer_id (S) + order_date (S)
#         LSI customer-total-amount-index：customer_id + total_amount (N)
#         GSI status-order_date-index：status (S) + order_date (S)
# 提示：先 aws configure get region 核对区域，再逐条执行。
set -euo pipefail
TABLE="OrdersIndexLab"
REGION="${AWS_DEFAULT_REGION:-ap-northeast-1}"
export AWS_DEFAULT_REGION="$REGION"

echo "== 0) 计数确认：基表与两个索引均为 12 条 =="
aws dynamodb scan --table-name "$TABLE" --select COUNT --output text --region "$REGION"
aws dynamodb scan --table-name "$TABLE" --index-name customer-total-amount-index --select COUNT --output text --region "$REGION"
aws dynamodb scan --table-name "$TABLE" --index-name status-order_date-index --select COUNT --output text --region "$REGION"

echo "== 1) 基表 Query：只能用 customer_id + order_date（返回 cust-ava 的 4 条，按订单时间升序）=="
aws dynamodb query --table-name "$TABLE" \
  --key-condition-expression "customer_id = :cid" \
  --expression-attribute-values '{":cid":{"S":"cust-ava"}}' \
  --region "$REGION"

echo "== 2) LSI Query：分区键不变，换排序键 total_amount 做范围查（预期 2 条：1299、3999）=="
aws dynamodb query --table-name "$TABLE" \
  --index-name customer-total-amount-index \
  --key-condition-expression "customer_id = :cid AND total_amount > :amt" \
  --expression-attribute-values '{":cid":{"S":"cust-ava"},":amt":{"N":"1000"}}' \
  --region "$REGION"

echo "== 3) GSI Query：status 是保留字，用 ExpressionAttributeNames 转义（DELIVERED 预期 6 条，按 order_date 升序）=="
aws dynamodb query --table-name "$TABLE" \
  --index-name status-order_date-index \
  --key-condition-expression "#st = :st" \
  --expression-attribute-names '{"#st":"status"}' \
  --expression-attribute-values '{":st":{"S":"DELIVERED"}}' \
  --region "$REGION"

echo "== 4) GSI Query：换状态 SHIPPED（预期 3 条）=="
aws dynamodb query --table-name "$TABLE" \
  --index-name status-order_date-index \
  --key-condition-expression "#st = :st" \
  --expression-attribute-names '{"#st":"status"}' \
  --expression-attribute-values '{":st":{"S":"SHIPPED"}}' \
  --region "$REGION"

echo "== 5) GSI Query：DELIVERED 且 order_date 在 2026-02-01 到 2026-03-01 之间（预期 3 条）=="
aws dynamodb query --table-name "$TABLE" \
  --index-name status-order_date-index \
  --key-condition-expression "#st = :st AND order_date BETWEEN :d1 AND :d2" \
  --expression-attribute-names '{"#st":"status"}' \
  --expression-attribute-values '{":st":{"S":"DELIVERED"},":d1":{"S":"2026-02-01"},":d2":{"S":"2026-03-01"}}' \
  --region "$REGION"

echo "== 6) 清理（本讲收尾）：bash cleanup.sh 删除演示表（索引随表删除）=="
