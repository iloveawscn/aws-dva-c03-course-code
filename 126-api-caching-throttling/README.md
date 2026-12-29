# 126 配置缓存与限流

这份素材对应 `126` 的课程实操演示。演示在 AWS API Gateway、CloudShell、Lambda 与 CloudWatch 中文控制台完成，全程东京区（`ap-northeast-1`）。演示 API `cache-demo-api`、函数 `cache-demo-function`、日志组与预置角色实验结束后请全部删除；阶段缓存演示期间按小时计费，清理必须先关闭缓存再删 API。

## 文件说明

| 文件 | 用途 |
| --- | --- |
| `cache-demo-function.py` | 演示后端函数（Python 3.13）：返回 `message` 与 UTC `generatedAt` |
| `prep-demo-api.py` | 录制前幂等预置（off-camera）：角色、函数、REST API `cache-demo-api`（`/time` GET 代理集成）、`prod` 阶段、关闭缓存 |
| `curl-cache-check.sh` | 两次 GET 对比 `generatedAt`（验证缓存命中） |
| `curl-throttle-loop.sh` | 快速连发 10 次请求打印状态码（验证 429） |
| `sample-cache-response.json` | 预期返回示例 |
| `cleanup.sh` | 关闭阶段缓存并轮询确认 → 删除 API → 删除 Lambda → 删除日志组 → 删除预置角色 → 只读复核 |

## 使用步骤

1. 录制前执行 `python3 prep-demo-api.py`（幂等）：得到 `cache-demo-api` 的 `prod` 阶段与调用 URL；确认 API 缓存处于关闭状态。
2. API Gateway 控制台 → `cache-demo-api` →「阶段」→ `prod` →「编辑」：开启 API 缓存，容量 `0.5 GB`，TTL `60` 秒，加密默认，确保 GET 方法缓存开启 →「保存更改」，等待缓存状态可用。
3. CloudShell 执行 `curl-cache-check.sh`：两次返回的 `generatedAt` 相同（缓存命中）。
4. 阶段详情 →「刷新缓存」→ 确认；CloudShell 再 GET 一次：`generatedAt` 变化（重新回源）。
5. 阶段编辑 → 限流：速率限制 `1`、突发限制 `2` → 保存；CloudShell 执行 `curl-throttle-loop.sh`：前两条 `200`，随后出现 `429`。
6. 阶段编辑查看 AWS WAF Web ACL 与客户端证书（保持未配置）→「取消」。
7. 清理：阶段编辑取消 API 缓存 → 保存 → 等缓存停止 → 删除 API → 删除函数 → 删除日志组 → 删除角色；或执行 `bash cleanup.sh`。

## 预期输出

- 缓存命中：第一次与第二次 GET 返回完全相同的 `generatedAt`（TTL 60 秒内）。
- 刷新缓存后：`generatedAt` 变为新的 UTC 时间戳。
- 限流：速率 1 / 突发 2 下快速连发 10 次，状态码序列为 `200` 后出现多个 `429`。
- 阶段详情处于可用状态后，缓存才能生效；开启缓存到就绪可能等待数分钟（官方口径最多约 4 分钟）。

## 成本与安全

- 0.5 GB 阶段缓存按小时计费，演示期间会产生少量费用；实验结束后第一步取消 API 缓存并确认停止，再删除 API 与其余资源。
- 预置脚本与清理脚本运行时才从 STS 取账号拼接 ARN，不打印账号 ID；文件不含真实账号 ID、密钥或个人信息。
- `curl-cache-check.sh`、`curl-throttle-loop.sh` 中的 `<API_ID>` 为占位符，录制前替换为控制台调用 URL 中的 API ID；不触碰其他 API 与资源。
