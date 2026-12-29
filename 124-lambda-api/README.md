# 124 Lambda 代理集成构建 API

这份素材对应 `124` 的课程实操演示。演示在 AWS Lambda、API Gateway、CloudShell 与 CloudWatch Logs 中文控制台完成，全程东京区（`ap-northeast-1`）。函数 `greeting-function` 与 REST API `greeting-api` 实验结束后请全部删除。

## 文件说明

| 文件 | 用途 |
| --- | --- |
| `greeting-function.py` | Lambda 代理集成函数（Python 3.13）：读取查询参数 `name` / `city`、请求头 `day`、JSON 请求体 `time`，返回 `statusCode` / `headers` / `body`（字符串） |
| `curl-commands.sh` | GET 与 POST 验证命令（把 `<API_ID>` 换成控制台 Invoke URL 里的 API ID） |
| `sample-responses.json` | GET 与 POST 的预期返回结构示例（占位符，不含真实账号信息） |
| `cleanup.sh` | 删除 REST API → 删除 Lambda → 删除日志组 → 清理自动新建执行角色 → 只读复核 |

## 使用步骤

1. Lambda 控制台 →「创建函数」→「从头开始创作」→ 函数名 `greeting-function` → 运行时 Python 3.13 → 执行角色选「创建具有基本 Lambda 权限的新角色」→ 创建。
2. 用 `greeting-function.py` 全文替换默认代码 →「部署」。
3. API Gateway 控制台 → REST API →「创建 API」→ 名称 `greeting-api`，区域端点 → 创建。
4. 创建资源 `helloworld`（不勾代理资源、不勾 CORS）→ 选中资源「创建方法」：方法类型 `ANY`，集成类型 Lambda 函数，勾选「Lambda 代理集成」，选择 `greeting-function` → 创建方法。
5. 「部署 API」→ 新阶段 `prod` → 部署；复制 Invoke URL。
6. 浏览器访问：`<Invoke URL>/helloworld?name=Alex&city=Tokyo`，看到 `Good day, Alex of Tokyo.` 与回显输入。
7. CloudShell 执行 `curl-commands.sh` 的 POST 命令（`day: Saturday`、请求体 `{"time":"morning"}`），看到 `Good morning, Alex of Tokyo. Happy Saturday!`。
8. Lambda 控制台 →「监控」→「查看 CloudWatch 日志」→ 最新日志流确认 `request` / `response` 两段打印；「配置」→「权限」确认资源策略允许 API Gateway 调用。

## 预期输出

- GET 返回 `Good day, Alex of Tokyo.`；`input.queryStringParameters` 含 `name` 与 `city`，`input.body` 为空对象。
- POST 返回 `Good morning, Alex of Tokyo. Happy Saturday!`；`input.headers` 含 `day`，`input.body` 为 `{"time": "morning"}`（解析后的对象）。
- 响应状态码 200，响应头包含 `content-type: application/json` 与 `x-custom-header`。
- 浏览器或不带 `day` 头时，时间段默认 `day`；不带 `time` 请求体时默认时间段也是 `day`。

## 成本与安全

- 只创建 1 个 Lambda 函数、1 个 REST API、1 个日志组并调用两次，用量极小；做完按 `cleanup.sh` 顺序删净。
- 函数只回显查询参数、请求头与请求体三个安全子集，不返回代理事件里的账号上下文；文件不含真实账号 ID、密钥或个人信息。
- 清理后复核 API、函数、日志组与自动新建执行角色均无残留。
