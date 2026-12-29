# Logs Insights 查询语句与预期结果

品牌：**顶云AWS爱好者**。对应 `180` 实操课「查看 CloudWatch Logs」。演示日志组 `/demo/order-service`，保留期 7 天，2 条日志流（`order-api-1` 5 条事件、`order-worker-1` 4 条事件），共 9 条结构化事件（INFO 5 / WARN 2 / ERROR 2）。

## 查询一：最近事件倒序

```sql
fields @timestamp, @message | sort @timestamp desc | limit 20
```

- `fields @timestamp, @message`：只输出时间戳与消息两个字段。
- `|`：把多个命令串成管道。
- `sort @timestamp desc`：按时间戳倒序（最新在最前）。
- `limit 20`：最多返回 20 条；本演示日志组共 9 条，全部返回。
- **预期结果**：9 条事件，按时间从新到旧排列。

## 查询二：只看 ERROR 事件

```sql
filter @message like /ERROR/ | sort @timestamp desc
```

- `filter @message like /ERROR/`：按 `@message` 字段做正则匹配，只保留消息中含 `ERROR` 的事件。
- `sort @timestamp desc`：按时间倒序。
- **预期结果**：2 条事件——
  1. `order-api-1`：`ERROR service=order-api action=payment_capture order_id=ORD-3003 error_code=PaymentDeclined ...`（最新一条告警）
  2. `order-worker-1`：`ERROR service=order-worker action=shipping_label order_id=ORD-3004 error_code=LabelTimeout ...`（稍早）

## 计费与使用提醒

- Logs Insights **按扫描的数据量计费**，不是按返回条数计费；`limit` 只限制返回条数，不会减少扫描量。
- 省钱习惯：查询前选准日志组、把时间范围缩到够用、先 `filter` 再聚合。
- 常见扩展：`parse @message "order_id=*" as order_id` 提取字段；`stats count(*) by error_code` 统计错误码分布。
- 日志组保留期决定存储时长与存储费用；演示日志组设为 7 天，实验结束后请立即删除。
- CloudWatch Logs 存应用运行日志；CloudTrail 记账号 API 操作审计，两者用途不同。
