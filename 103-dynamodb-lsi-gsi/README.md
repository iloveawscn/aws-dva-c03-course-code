# 创建 LSI 与 GSI（OrdersIndexLab 演示数据与命令）

品牌：**顶云AWS爱好者**。本目录是 `103` 实操课的演示数据与配套脚本：一张按需容量模式的 `OrdersIndexLab` 订单表，基表主键为复合键——分区键 `customer_id`（String）+ 排序键 `order_date`（String，ISO 8601）；建表时创建本地二级索引 `customer-total-amount-index`（分区键同基表，排序键 `total_amount`，Number，投影 ALL）；建表后创建全局二级索引 `status-order_date-index`（分区键 `status`，排序键 `order_date`，投影 ALL）。

## 文件清单

- `orders-index-items.json`：12 条演示订单，batch-write-item 请求格式（表名 `OrdersIndexLab` 映射，每条 PutRequest）。5 个客户分区（`cust-ava` 4 条、其余各 2 条），每条都带齐 `customer_id`/`order_date`/`total_amount`/`status` 等索引键属性。
- `load-data.sh`：一键灌数脚本。核对区域 → 校验 `OrdersIndexLab` 已按本讲创建 → 空表才批量写入（可重复执行）→ 复核 12 条。
- `query-index-commands.sh`：LSI 与 GSI 查询命令清单（LSI 按 `customer_id + total_amount` 范围查；GSI 按 `status` 与日期区间查，`status` 保留字用 `#st` 转义），带预期条数注释。
- `cleanup.sh`：删除演示表并等待删除完成；索引随表删除，按需模式删表即停费。

## 预期结果对照

| 操作 | 条件 | 预期条数 |
| :--- | :--- | :---: |
| 基表 Query | `customer_id = cust-ava` | 4 |
| LSI Query | `customer_id = cust-ava AND total_amount > 1000` | 2（1299、3999，按金额升序） |
| GSI Query | `status = DELIVERED` | 6（按 `order_date` 升序） |
| GSI Query | `status = SHIPPED` | 3 |
| GSI Query | `status = DELIVERED AND order_date BETWEEN 2026-02-01 AND 2026-03-01` | 3 |

## 使用方式

先按课时步骤在控制台创建 `OrdersIndexLab`（分区键 `customer_id` 字符串 + 排序键 `order_date` 字符串，表设置选「自定义设置」→「二级索引」→「本地索引」：索引名 `customer-total-amount-index`、排序键 `total_amount` 数字、投影「全部」）。灌数后，在表详情「索引」标签页创建全局索引 `status-order_date-index`（分区键 `status` 字符串、排序键 `order_date` 字符串、投影「全部」）。

在 CloudShell 执行：

```bash
aws dynamodb batch-write-item --request-items file://orders-index-items.json
```

或在本地/CloudShell 依次执行 `bash load-data.sh`、`bash query-index-commands.sh`、`bash cleanup.sh`。

## 核心考点速记

- LSI 只能建表时创建，建好表后控制台「索引」标签页只能追加 GSI；LSI 既不能补建也不能删除。
- LSI 与基表共享分区键、共享读写容量，支持强一致读；每表最多 5 个，单分区键带索引数据集合上限 10 GB。
- GSI 分区键与排序键都可自选，建表后随时可加可删；独立存储与容量，只支持最终一致读；每表默认最多 20 个；新建时对已有数据异步回填（状态「正在创建」→「活动」）。
- 投影类型：`ALL`（全部）/ `KEYS_ONLY`（仅键）/ `INCLUDE`（仅键 + 指定属性）。
