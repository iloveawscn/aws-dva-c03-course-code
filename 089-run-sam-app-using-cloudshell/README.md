# 089 CloudShell 运行 SAM 应用

这份素材对应 `089` 的课程实操演示，品牌为 **顶云AWS爱好者**。全部命令在 AWS CloudShell 内执行（东京区），SAM 应用运行时 Python 3.13。

## 文件说明

| 文件 | 用途 |
| --- | --- |
| `sam-commands.sh` | 环境确认 → `sam init` → `sam build` → `sam deploy --guided` 问答要点 → `curl` 验证 |
| `template.yaml` | `sam init` 生成的 SAM 模板（Transform + AWS::Serverless::Function + /hello REST API） |
| `hello_world/app.py` | 处理函数代码（返回 `{"message": "hello world"}`） |
| `cleanup-commands.sh` | 删应用栈 → 删 SAM 托管栈 → 清空并删版本化制品桶 → 删 Lambda 日志组 → 只读复核 |

## 使用步骤

1. 打开 CloudShell（东京区），`python --version` 确认版本；`sam init` 的运行时参数与实际输出对齐到受支持版本（本演示为 Python 3.13）。
2. `sam init --runtime python3.13 --dependency-manager pip --app-template hello-world --name sam-app`，`cd sam-app && ls` 查看结构。
3. `sam build`，等 Build Succeeded。
4. `sam deploy --guided` 逐项应答：栈名回车（sam-app）、区域回车（当前区）、确认更改 Y、允许 SAM CLI 创建 IAM 角色 Y、失败保留状态 N、无鉴权确认 Y、保存参数 Y、配置文件与默认环境直接回车。
5. 部署完成，从 CloudFormation `sam-app` 栈「输出」页签复制 HelloWorldApi 端点，浏览器与 `curl` 各访问一次，预期返回 `{"message": "hello world"}`。
6. 实验结束执行 `cleanup-commands.sh`：先删 `sam-app` 栈，再删 `sam-cli-managed-default` 托管栈；制品桶是版本化桶，必须先删全部版本与删除标记再删桶；最后删 Lambda 日志组（函数名带随机后缀，脚本按前缀清理）。

## 预期输出

- `sam build`：`Build Succeeded`。
- `sam deploy --guided`：先建 `sam-cli-managed-default` 托管栈（制品桶），再建 `sam-app` 应用栈（Lambda 函数 + 执行角色 + REST API），最终 `Successfully created/updated stack`。
- 访问端点：`{"message": "hello world"}`。

## 成本与安全

- Lambda 免费额度、API Gateway 免费额度、CloudFormation 免费，本实验预期零费用。
- 文件不含真实账号 ID、密钥或个人信息；所有资源用完即删。
