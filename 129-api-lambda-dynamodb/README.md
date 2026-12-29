# 129 API+Lambda+DynamoDB 微服务

这份素材对应 `129` 的课程实操演示。演示在 IAM、Lambda、API Gateway、DynamoDB 与 CloudWatch 中文控制台完成，全程东京区（`ap-northeast-1`），无 CloudShell。表 `lambda-apigateway`、API `DynamoDBOperations`、函数 `LambdaFunctionOverHttps`、日志组、角色与策略实验结束后请全部删除。

## 文件说明

| 文件 | 用途 |
| --- | --- |
| `lambda-apigateway-policy.json` | IAM 策略：DynamoDB 六个动作收窄到 `lambda-apigateway` 表 ARN（账号段 `*`）+ Logs 写权限（资源 `*`） |
| `microservice-function.py` | Lambda 非代理函数（Python 3.13）：create / read / update / delete / list / echo / ping，返回精简 JSON 载荷 |
| `test-echo-event.json` | Lambda 函数 echo 测试事件 |
| `test-create-event-1.json` | API 控制台 Test 第一条创建事件（`item-1001`，number 5） |
| `test-create-event-2.json` | API 控制台 Test 第二条创建事件（`item-1002`，number 10） |
| `test-update-event.json` / `test-list-event.json` | 可选 update / list 测试事件（本讲不演示） |
| `cleanup.sh` | 删表 → 删 API → 删 Lambda → 删日志组 → 分离并删角色 → 删策略 → 只读复核 |

## 使用步骤

1. IAM →「策略」→「创建策略」→ JSON 页签粘贴 `lambda-apigateway-policy.json` → 名称 `lambda-apigateway-policy` → 创建。
2. IAM →「角色」→ 可信实体「AWS 服务」→ 用例 Lambda → 附加 `lambda-apigateway-policy` → 名称 `lambda-apigateway-role` → 创建。
3. Lambda →「创建函数」→「从头开始创作」→ 名称 `LambdaFunctionOverHttps`，运行时 Python 3.13，执行角色选「使用现有角色」→ `lambda-apigateway-role` → 创建；用 `microservice-function.py` 替换代码 → 部署。
4. Lambda「测试」页签新建 echo 测试事件（`test-echo-event.json`）→ 运行，看到 `result: Success` 与载荷回显。
5. API Gateway → REST API →「创建 API」`DynamoDBOperations`（区域端点）→ 创建资源 `dynamodbmanager` → 创建方法：POST、Lambda 函数、**不勾选 Lambda 代理集成**、选择 `LambdaFunctionOverHttps`。
6. DynamoDB →「表」→「创建表」：表名 `lambda-apigateway`，分区键 `id`（String），其余默认（按需）→ 创建，等状态「活动」。
7. API Gateway → `/dynamodbmanager` → POST →「测试」页签：请求体粘贴 `test-create-event-1.json` → 测试 → 状态码 200；DynamoDB → 表 →「浏览表项目」看到 `item-1001`。
8. 再用 `test-create-event-2.json` 测试一次 → DynamoDB 刷新/扫描看到 `item-1001` 与 `item-1002` 两条。
9. 清理：删表 → 删 API → 删 Lambda → 删日志组 → 分离策略并删角色 → 删策略；或执行 `bash cleanup.sh`。

## 预期输出

- echo 测试：`{"operation": "echo", "result": "Success", "payload": {...}}`。
- 创建测试：状态码 200，响应体 `{"operation": "create", "item": {"id": {"S": "item-1001"}, "number": {"N": "5"}}}`（第二条为 `item-1002` / `10`）。
- DynamoDB「浏览表项目」显示两条数据；无部署阶段，控制台 Test 直接调用方法。
- 若表名、分区键与函数/事件不一致，返回体里会出现 `error` 字段；按提示核对三处名称。

## 成本与安全

- 1 张 DynamoDB 按需表写入 2 条小条目、Lambda 约 3 次调用、1 个 REST API 仅控制台测试，用量很小；做完按上述顺序删净并复核。
- 策略的 DynamoDB 资源只允许目标表，账号段用 `*` 占位；文件不含真实账号 ID、密钥或个人信息；响应不含 `ResponseMetadata` 与随机请求 ID。
- 清理后复核表、API、函数、日志组、角色与策略列表均无残留。
