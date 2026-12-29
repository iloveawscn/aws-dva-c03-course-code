# 查看 CloudWatch Logs（演示日志初始化与 Insights 查询）

品牌：**顶云AWS爱好者**。本目录对应 `180` 实操课「查看 CloudWatch Logs」：用一套干净的演示日志组 `/demo/order-service` 演示日志组 → 日志流 → 日志事件三层结构、时间范围与关键词筛选、指标/订阅筛选器入口，以及 Logs Insights 两条真实查询与按扫描量计费口径。

## 文件清单

- `setup-sample-logs.sh`：幂等初始化脚本——清理同名旧日志组 → 创建 `/demo/order-service`（保留期 7 天）→ 创建 `order-api-1`、`order-worker-1` 两条流 → 写入 9 条结构化事件（INFO 5 / WARN 2 / ERROR 2）→ 复核 9 条。
- `insights-queries.md`：两条 Logs Insights 查询语句、逐段解释与预期结果（查询一 9 条倒序；查询二 2 条 ERROR）。
- `cleanup.sh`：幂等删除日志组 `/demo/order-service` 并只读确认不存在（日志流与事件随组删除）。
- `README.md`：使用方式、控制台步骤、成本与清理说明。

## 使用方式

课前初始化（区域默认 `ap-northeast-1`）：

```bash
bash setup-sample-logs.sh
```

在 CloudWatch 中文控制台查看「日志 → 日志组 → /demo/order-service」与「Logs Insights」并运行两条查询。

实验后清理：

```bash
bash cleanup.sh
```

## 演示事件一览

| 日志流 | 级别 | 关键内容 |
| :--- | :--- | :--- |
| `order-api-1` | INFO | `create_order`（ORD-3001，cust-ava，42ms） |
| `order-api-1` | INFO | `payment_authorized`（ORD-3001，amount=3999） |
| `order-api-1` | WARN | `inventory_check`（ORD-3002，stock=2，requested=5，BACKORDER） |
| `order-api-1` | ERROR | `payment_capture`（ORD-3003，PaymentDeclined，retryable=false） |
| `order-api-1` | INFO | `health_check`（status=OK） |
| `order-worker-1` | INFO | `fulfillment_started`（ORD-3001，warehouse=TYO-1） |
| `order-worker-1` | ERROR | `shipping_label`（ORD-3004，LabelTimeout，retryable=true） |
| `order-worker-1` | WARN | `queue_depth`（orders-priority，depth=128，threshold=100） |
| `order-worker-1` | INFO | `fulfillment_completed`（ORD-3001，860ms） |

## 预期结果

- 日志组列表：`/demo/order-service`，保留期 7 天。
- 日志流：`order-api-1`（5 条）、`order-worker-1`（4 条）。
- 关键词筛选：`order-api-1` 中筛选 `ERROR` → 1 条（PaymentDeclined）。
- Logs Insights 查询一 → 9 条，按时间倒序；查询二 → 2 条（PaymentDeclined、LabelTimeout），按时间倒序。

## 成本与清理

- 9 条小事件 + 7 天保留期 + 两次查询扫描量不足 1 KB，全部在免费额度量级内，费用 $0。
- 实验结束后执行 `bash cleanup.sh` 或控制台「删除日志组」，日志流与事件随组删除，无存储费用残留。
- Logs Insights 按扫描数据量计费（非返回条数）；`limit` 不减少扫描量，查询前选准日志组与时间范围。
