# DynamoDB TTL 示例项目

这份 `ttl_items.json` 对应 `105` 演示表的初始项目，品牌为 **顶云AWS爱好者**。把项目导入测试表后，在 TTL 设置中使用 `expiration_time` 属性；TTL 值必须是数字类型的 Unix 时间戳（秒），不是毫秒，也不是带引号的字符串。

## 生成测试时间戳

```bash
# 未来 10 分钟（GNU date）
date -u -v+10M +%s  # macOS
# 或在 Python 中：int(time.time()) + 600
```

录制演示为了立即命中预览，会使用当前时间减三分钟的测试值。生产环境应使用未来时间，并注意 TTL 删除是后台异步行为。
