# DynamoDB Query API（命令清单与演示数据）

品牌：**顶云AWS爱好者**。本目录对应 `101` 实操课：在 CloudShell 中练习 `aws dynamodb query` 的分区键等值、排序键范围、过滤器与倒序查询。演示数据与 `095-create-dynamodb-tables/`、`100-dynamodb-scan-api/` 共用同一张 `Orders` 表（12 条订单），单讲独立可复现。

## 文件清单

- `orders-items.json`：与 095/100 逐字节一致的 12 条演示订单（batch-write 格式）。
- `load-data.sh`：一键复现（核对区域 → 缺表建表 → 空表灌数 → 复核计数）。
- `cleanup.sh`：删除演示表（本讲结尾用它收尾，删表即停费）。
- `query-commands.sh`：课程演示命令清单，逐条带注释与预期结果。

## 预期结果对照

以 `ava@example.com` 名下 4 笔订单为主演示对象：

| 命令要点 | Count | ScannedCount | 结论 |
| :--- | :---: | :---: | :--- |
| 分区键等值 `customer_id = :cid` | 4 | 4 | 只读目标分区，默认按排序键升序 |
| 只给排序键条件（反例） | - | - | `ValidationException`：分区键必填 |
| `AND order_date BETWEEN :d1 AND :d2` | 2 | 2 | 排序键范围：2026-01-31 至 2026-03-31 |
| `begins_with(order_date, :p)`（2026-03） | 1 | 1 | 排序键前缀查询 |
| 上表范围 + `--filter-expression "status = :st"`（DELIVERED） | 1 | 3 | 过滤发生在读取之后，省返回不省读取 |
| `--scan-index-forward false` | 4 | 4 | 倒序：最新订单排最前 |

`KeyConditionExpression` 的语法边界：分区键只能等值比较，范围运算（`BETWEEN`、`begins_with`、`>`/`<` 等）只能落在排序键上；非键属性的条件交给 `--filter-expression`。旧版 `--key-conditions` 是遗留参数，2026 请统一使用 `--key-condition-expression`。
