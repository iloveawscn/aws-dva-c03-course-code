# 078 使用版本与别名

这份素材对应 `078` 的课程实操演示，品牌为 **顶云AWS爱好者**。函数与命令全部在 Lambda 控制台与 AWS CloudShell 完成，运行时 Python 3.13。

## 文件说明

| 文件 | 用途 |
| --- | --- |
| `lambda_function.py` | `$LATEST` 初版代码：返回默认消息 |
| `lambda_function_v1.py` | 发布版本 1 前粘贴：返回 `Executed our first version` |
| `lambda_function_v2.py` | 发布版本 2 前粘贴：返回 `Executed our second version` |
| `invoke-commands.sh` | 默认调用、限定版本调用、别名分流调用与预期输出说明 |
| `cleanup.sh` | 删除函数（版本与别名随之删除）、日志组与临时文件 |

## 使用步骤

1. Lambda 控制台创建函数 `myversiontest`（Python 3.13，默认执行角色）。
2. CloudShell 里先跑默认调用与显式 `$LATEST` 调用，两者输出一致。
3. 粘贴 `lambda_function_v1.py` 并部署，「版本」页签发布新版本 → 版本 1；用 `函数名:1` 点名调用。
4. 回 `$LATEST` 改回默认消息并部署，验证版本 1 不受影响；再粘贴 `lambda_function_v2.py` 部署并发布版本 2。
5. 「别名」页签创建别名 `myapp` 指向版本 1，路由配置给版本 2 设 50% 权重；反复调用 `函数名:myapp` 观察分流。
6. 实验结束执行 `cleanup.sh`。

## 预期输出

- 默认调用：`ExecutedVersion: $LATEST`，响应 `Hello from Lambda!`。
- 版本调用：`:1` 与 `:2` 分别返回两段冻结的消息，`$LATEST` 改动不影响已发布版本。
- 别名调用：`:myapp` 反复执行时输出在两个版本之间交替，比例接近 50/50。

## 成本与安全

- Lambda 调用与 CloudShell 均在免费额度内，本实验预期零费用。
- 文件不含真实账号 ID、密钥或个人信息；所有资源用完即删。
