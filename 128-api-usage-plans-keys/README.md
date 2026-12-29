# 128 使用计划与 API 密钥

这份素材对应 `128` 的课程实操演示。演示在 AWS API Gateway 中文控制台完成，验证走浏览器，清理覆盖 Lambda/CloudWatch/IAM，全程东京区（`ap-northeast-1`）。使用计划、API 密钥、演示 API（含 `prod`/`platinum` 两阶段）、函数与日志组实验结束后请全部删除。

## 文件说明

| 文件 | 用途 |
| --- | --- |
| `usage-demo-function.py` | 演示后端函数（Python 3.13）：返回 `hello from usage demo` |
| `prep-demo-api.py` | 录制前幂等预置（off-camera）：角色 `usage-demo-function-role`、函数、REST API `usage-demo-api`（`/hello` GET 代理集成）、`prod` 阶段；方法默认不要求 API 密钥 |
| `usage-call-example.sh` | 带 `x-api-key` 的调用示例（占位符；画面不执行避免密钥入镜） |
| `sample-usage-plan.json` | 基础版/白金版计划参数样例 |
| `cleanup.sh` | 删使用计划 → 删 API 密钥 → 删 API → 删 Lambda → 删日志组 → 删执行角色 → 只读复核 |

## 使用步骤

1. 录制前执行 `python3 prep-demo-api.py`（幂等）：创建/重置 `usage-demo-api`（`prod` 阶段）、`usage-demo-function`、角色；记录调用 URL 的 API ID。
2. API Gateway → `usage-demo-api` → 资源 `hello` → GET →「方法请求」→「编辑」→ 勾选「API 密钥必需」→ 保存。
3. 浏览器打开 `prod` 调用 URL（不带密钥）→ 返回 403。
4. 「API 密钥」→「创建 API 密钥」：名称 `demo-customer-a`，自定义值 `demo-customer-a-key-2026`（演示值），保存。
5. 「使用计划」→「创建使用计划」`basic-plan`：速率 10、突发 20、配额每天 1000；详情里添加 API 密钥 `demo-customer-a`，再添加 API 阶段 `usage-demo-api` + `prod`（方法级限流不单独设）。
6. 「API 密钥」→ 创建 `demo-customer-b`（值 `demo-customer-b-key-2026`）；回 API →「阶段」→「部署 API」→ 新阶段 `platinum`；「使用计划」→ 创建 `platinum-plan`（速率 50、突发 100、配额每月 10000）→ 添加密钥 `demo-customer-b` 与 API 阶段 `usage-demo-api` + `platinum`。
7. 清理：删除 `basic-plan`、`platinum-plan` → 删除两把 API 密钥 → 删除 API（两阶段一起消失）→ 删除函数 → 删除日志组 → 删除角色；或执行 `bash cleanup.sh`。

## 预期输出

- 未开启 API 密钥必需时，浏览器不带密钥可访问；开启后返回 403。
- 密钥列表初始「使用计划」列为空；添加后显示 `basic-plan` / `platinum-plan`。
- 计划详情显示绑定的 API 密钥与 `usage-demo-api` 的 `prod` / `platinum` 阶段。
- 超限流或超配额均返回 429（本讲不压测，只讲口径）。

## 成本与安全

- 调用次数极少（仅一次无密钥 403 验证），无固定费用；用量很小，做完按上述顺序清理并复核。
- 密钥值使用明文演示自定义值，不是真实凭据；生产应让控制台自动生成随机值；文件不含真实账号 ID、密钥或个人信息。
- 清理后复核使用计划、API 密钥、API、Lambda、日志组与角色列表均无残留。
