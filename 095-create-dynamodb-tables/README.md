# 创建 DynamoDB 表（Orders 演示数据）

品牌：**顶云AWS爱好者**。本目录是 `095` 实操课的演示数据与灌数脚本：一张按需容量模式的 `Orders` 订单表，主键为复合键——分区键 `customer_id`（String，客户邮箱）+ 排序键 `order_date`（String，ISO 8601 时间戳）。同一套 12 条演示订单同时服务于 Scan 与 Query 两讲，本目录与 `100-dynamodb-scan-api/`、`101-dynamodb-query-api/` 中的数据文件逐字节一致。

## 文件清单

- `orders-items.json`：12 条订单，batch-write-item 请求格式（表名 `Orders` 映射，每条 PutRequest）。5 个客户分区，属性含 `order_id`/`category`/`qty`/`price`/`status`，部分条目可选 `brand`/`color`/`size`，用于演示无模式下属性可缺省。
- `load-data.sh`：一键复现脚本。核对区域 → 缺表按需模式建表（`wait table-exists`）→ 空表才批量写入（可重复执行）→ 复核计数。
- `cleanup.sh`：删除演示表并等待删除完成；按需模式删表即停费。

## 使用方式

控制台建表（表名 `Orders`、分区键 `customer_id` 字符串、排序键 `order_date` 字符串、默认设置即按需容量）后，在 CloudShell 执行：

```bash
aws dynamodb batch-write-item --request-items file://orders-items.json
```

或直接跑 `bash load-data.sh` 一键建表加灌数。
