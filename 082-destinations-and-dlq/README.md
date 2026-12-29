# 082 Destinations 与 DLQ

这份素材对应 `082` 的课程实操演示，品牌为 **顶云AWS爱好者**。函数与命令在 Lambda 控制台与 AWS CloudShell 完成，运行时 Python 3.13。本实验只使用 SQS 队列接收目标记录与死信兜底，全程不涉及任何邮箱。

## 文件说明

| 文件 | 用途 |
| --- | --- |
| `lambda_function.py` | 粘贴到 Lambda 控制台的函数代码：Success=true 正常返回，否则抛异常模拟失败执行 |
| `payload-success.json` | 成功载荷原文 `{"Success":true}` |
| `payload-failure.json` | 失败载荷原文 `{"Success":false}` |
| `invoke-commands.sh` | 成功/失败两条异步调用命令（载荷已按 base64 内联）与清理命令 |
| `cleanup.sh` | 删队列 → 删函数 → 删日志组 → 只读复核 |

## 使用步骤

1. Lambda 控制台创建函数 `dest-test`（Python 3.13，默认执行角色），粘贴 `lambda_function.py` 后部署。
2. SQS 控制台创建标准队列 `my-queue`（默认设置）。
3. 函数页「添加目标」两次：异步调用 + 失败时 → SQS `my-queue`；异步调用 + 成功时 → SQS `my-queue`（控制台自动补执行角色权限）。
4. CloudShell 按 `invoke-commands.sh` 先后执行成功、失败两条命令（各返回 202），在队列「发送和接收消息 → 轮询消息」查看两条调用记录。
5. 删除两条消息与两个目标；「配置 → 异步调用 → 编辑」配置死信队列指向 `my-queue`（最大重试次数默认 2、事件最长保留 6 小时保持默认）。
6. 重跑失败命令并轮询队列：死信消息体是原始事件 `{"Success":false}`。
7. 实验结束执行 `cleanup.sh`。

## 预期输出

- 异步调用：`StatusCode: 202`，`response.json` 为空文件。
- 目标记录：消息体含请求与响应（成功记录 `Function succeeded`；失败记录 `I am failing!`）。
- 死信记录：消息体只有原始事件 `{"Success":false}`；投递延迟从几十秒到几分钟不等。

## 成本与安全

- Lambda、SQS、CloudWatch Logs 均在免费额度内，本实验预期零费用。
- 文件不含真实账号 ID、密钥或个人信息；所有资源用完即删。
