# 启用 Global Table（GlobalOrdersLab 参数与复现脚本）

品牌：**顶云AWS爱好者**。本目录对应 `109` 实操课「启用 Global Table」：一张东京区域的按需演示表 `GlobalOrdersLab`，在控制台为它创建新加坡 `ap-southeast-1` 副本，验证 DynamoDB Streams 新旧映像前置条件、跨区多活双向同步、冲突与一致性口径，最后先删副本再删主表。

## 文件清单

- `table-params.md`：表 / 流 / 副本参数、控制台步骤摘要、考点口径与清理顺序。
- `global-orders-items.json`：3 条预置订单（`GBL-301`/`GBL-302`/`GBL-303`），batch-write-item 格式（表名 `GlobalOrdersLab` 映射）。
- `create-item-gbl-101.json`：课内东京区「创建项目 → JSON 视图」测试订单参考（普通 JSON 格式；如控制台要求 DynamoDB JSON 类型标注，按当日格式改写）。
- `setup_table.py`：`boto3` 创建 `GlobalOrdersLab`（按需 + `StreamSpecification: NEW_AND_OLD_IMAGES`），等待就绪后空表灌入 3 条预置订单。
- `add_replica.py`：`boto3 update_table(ReplicaUpdates=[Create: ap-southeast-1])` 并为副本状态轮询到 `ACTIVE`。
- `cleanup.py`：`boto3` 先删新加坡副本并等待消失，再删东京主表，最后东京/新加坡双区只读验空。
- `reproduce.sh`：一键入口（`setup` / `replica` / `cleanup`）。

## 使用方式

课前准备（东京区，已配置凭证并核对区域）：

```bash
bash reproduce.sh setup
```

在控制台创建副本、写入 `GBL-101`、切新加坡验证与反向修改。若想用脚本复现副本：

```bash
bash reproduce.sh replica
```

实验后清理（务必先删副本再删主表）：

```bash
bash reproduce.sh cleanup
```

## 预期结果

- setup 后：东京区 `GlobalOrdersLab` 状态 `ACTIVE`，Scan 计数为 3，流状态 `ENABLED`。
- 东京写入 `GBL-101` 后：东京 4 条；新加坡副本 4 条（含 `GBL-101`）。
- 新加坡把 `GBL-101` 改为 `status=SHIPPED` 并加 `updated_in=ap-southeast-1` 后：东京刷新同步可见。
- cleanup 后：东京与新加坡 `list_tables` 均无 `GlobalOrdersLab`。
