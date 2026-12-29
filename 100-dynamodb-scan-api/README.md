# DynamoDB Scan API（命令清单与演示数据）

品牌：**顶云AWS爱好者**。本目录对应 `100` 实操课：在 CloudShell 中练习 `aws dynamodb scan` 的过滤、投影与分页参数。演示数据与 `095-create-dynamodb-tables/`、`101-dynamodb-query-api/` 共用同一张 `Orders` 表（12 条订单），单讲独立可复现。

## 文件清单

- `orders-items.json`：与 095 逐字节一致的 12 条演示订单（batch-write 格式）。
- `load-data.sh`：一键复现（核对区域 → 缺表建表 → 空表灌数 → 复核计数），表缺失或被删时跑它即可。
- `cleanup.sh`：删除演示表。
- `scan-commands.sh`：课程演示命令清单，逐条带注释与预期结果。

## 预期结果对照

| 命令要点 | Count | ScannedCount | 结论 |
| :--- | :---: | :---: | :--- |
| 只给表名 | 12 | 12 | 全表读取 |
| `--filter-expression "status = :st"`（SHIPPED） | 4 | 12 | 读完再过滤，不省读取容量 |
| `--filter-expression "price > :p"`（1000） | 4 | 12 | 同上 |
| `--projection-expression "category, price"` | 12 | 12 | 只裁返回列，不裁读取 |
| `--projection-expression "brand"` | 12 | 12 | 缺失属性返回空，不报错 |
| `--page-size 5` | 12 | 12 | 只影响 CLI 每趟拉取条数 |
| `--max-items 5` | 5 | - | 返回 5 条 + `NextToken` 翻页令牌 |
| `--starting-token <NEXT_TOKEN>` | 7 | - | 从断点续读 |

Scan 按分区逐个扫描，单次调用最多读取约 1 MB 数据，超出自动分页；`--filter-expression` 与 `--projection-expression` 都发生在读取之后，均不降低读取容量消耗。常规应用查询应使用 Query（见 `101-dynamodb-query-api/`），Scan 适合全量导出、备份与统计场景。
