# 075 调用函数

这份素材对应 `075` 的课程实操演示，品牌为 **顶云AWS爱好者**。函数与命令全部在 AWS CloudShell 与 Lambda 控制台完成，运行时 Python 3.13。

## 文件说明

| 文件 | 用途 |
| --- | --- |
| `lambda_function.py` | 粘贴到 Lambda 控制台代码编辑器的函数代码（默认返回 + 打印事件） |
| `payload.json` | 测试载荷：两个键值对，演示自定义输入 |
| `invoke-commands.sh` | 同步调用、无载荷调用、异步调用三条命令与预期输出说明 |
| `cleanup.sh` | 删除演示函数、日志组与 CloudShell 临时文件 |

## 使用步骤

1. Lambda 控制台创建函数 `mytestfunction`（Python 3.13，默认执行角色），粘贴 `lambda_function.py` 后部署。
2. 打开 CloudShell（与函数同区域），按 `invoke-commands.sh` 逐条执行。
3. 同步调用返回状态码 200 与 `ExecutedVersion: $LATEST`；异步调用返回 202，响应文件为空。
4. 实验结束执行 `cleanup.sh`，确认函数列表无残留。

## 预期输出

- 同步调用：`StatusCode: 200`、`ExecutedVersion: $LATEST`，`response.json` 内容为 `Hello from Lambda!`。
- 异步调用：`StatusCode: 202`，`response.json` 为空文件；函数执行结果稍后出现在 CloudWatch 日志组 `/aws/lambda/mytestfunction`。

## 成本与安全

- Lambda、CloudShell、CloudWatch Logs 均在免费额度内，本实验预期零费用。
- 文件不含真实账号 ID、密钥或个人信息；所有资源用完即删。
