# GlobalOrdersLab 参数与步骤清单

品牌：**顶云AWS爱好者**。本文件对应 `109` 实操课「启用 Global Table」的演示表、流、副本参数与清理顺序。

## 一、演示表参数

| 参数 | 值 |
| :--- | :--- |
| 表名 | `GlobalOrdersLab` |
| 源区域 | 东京 `ap-northeast-1` |
| 副本区域 | 新加坡 `ap-southeast-1` |
| 容量模式 | 按需（`PAY_PER_REQUEST`） |
| 分区键 | `order_id`（String） |
| 排序键 | 无 |
| DynamoDB Streams | `StreamEnabled=true`，`StreamViewType=NEW_AND_OLD_IMAGES`（全局表前置条件） |
| 预置订单 | 3 条：`GBL-301`（CREATED）、`GBL-302`（SHIPPED）、`GBL-303`（DELIVERED） |

## 二、课内写入与双向同步验证

1. 东京区「探索表项目 → 创建项目 → JSON 视图」写入测试订单：`GBL-101`，`status=CREATED`，`region=ap-northeast-1`，`amount=120`（参考 `create-item-gbl-101.json`）。
2. 切顶栏区域到新加坡（`ap-southeast-1`），在副本表「探索表项目」看到 4 条订单（含 `GBL-101`）。
3. 新加坡区修改 `GBL-101`：`status` 改为 `SHIPPED`，新增属性 `updated_in=ap-southeast-1`，保存。
4. 切回东京区刷新，确认 `status=SHIPPED`、`updated_in=ap-southeast-1`，验证双向多活同步。

## 三、控制台步骤摘要（中文界面）

1. `DynamoDB → 表 → GlobalOrdersLab → 全局表`（现行版本 Global Tables `2019.11.21`）。
2. 点「创建副本」→ 副本区域选「亚太地区（新加坡）ap-southeast-1」→ 页面提示自动开启 DynamoDB 流（新旧映像）并使用服务关联角色 → 确认创建。
3. 副本状态「正在创建」→「活动」（数分钟到十几分钟）。
4. 在「流」标签页核验视图类型为「新映像和旧映像」。
5. 清理由东京区「全局表」先删除新加坡副本，等副本消失后，再回「表」列表删除东京主表。

## 四、关键口径

- **前置条件**：基表必须开启 DynamoDB Streams 且视图类型为 `NEW_AND_OLD_IMAGES`；控制台创建副本时自动开启，CLI/API 需先自行配置。
- **服务关联角色**：`AWSServiceRoleForDynamoDBReplication` 由 DynamoDB 自动创建，无需手工配置。
- **多活模型**：每个副本均可独立读写（multi-master）；写入异步复制到其他副本，通常约 1 秒级。
- **冲突解决**：最后写入胜出（按时间戳）。
- **一致性**：跨区域复制为异步，副本读取只保证最终一致；应用应读本地副本降低延迟。
- **计费**：每个副本区域各自计费（读写请求 + 存储 + 流读取）；本实验 4 条小项目，两个区域合计约 `$0.001` 量级。

## 五、清理顺序

1. 先删除新加坡副本（副本存在期间持续按两个区域计费）。
2. 等待副本从全局表列表消失。
3. 回表列表删除东京主表并输入确认词。
4. 分别切到东京与新加坡区域确认表列表为空。
5. 可执行 `python3 cleanup.py` 自动完成以上步骤并双区只读验空。
