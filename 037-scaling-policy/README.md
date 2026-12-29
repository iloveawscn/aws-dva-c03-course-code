# 037 创建扩展策略

对应课时 `037` 的实操脚本。演示在东京区（`ap-northeast-1`）完成：在 Auto Scaling 组与 ALB 上创建目标跟踪动态扩缩策略，压测触发扩容，观察 4 台实例健康并轮询。

## 文件

| 文件 | 说明 |
| --- | --- |
| `generate-load.sh` | 压测脚本：向 ALB DNS 并发 200 请求并等待，可指定轮数（`bash generate-load.sh <ALB-DNS> 3`） |
| `sample-target-tracking-policy.json` | 目标跟踪策略参数样例：指标 `ALBRequestCountPerTarget`、目标值 50，仅作参数对照 |
| `README.md` | 本说明 |

## 操作顺序

1. 准备基础环境：启动模板 `hol-asg-lt`（Amazon Linux 2023、t3.micro、用户数据返回可用区与实例标识）、目标组 `hol-asg-tg`、ALB `hol-asg-alb`、ASG `hol-asg-demo`（min 2 / desired 2 / max 2，两个可用区）、两个安全组。
2. Auto Scaling 组 → `hol-asg-demo` → 编辑：最大容量 2 → 4；网络 → 编辑 → 加入第三个可用区子网。
3. 负载均衡器 → `hol-asg-alb` → 网络映射 → 编辑子网 → 勾选第三个可用区子网 → 保存更改。
4. Auto Scaling 组 →「自动扩缩」→ 创建动态扩缩策略：目标跟踪 → 应用负载均衡器 → 请求计数/目标 → 目标组 `hol-asg-tg` → 目标值 50 → 创建。
5. 到 CloudWatch「全部告警」查看自动生成的高/低两个告警：高告警请求数 >50（3 个数据点/3 分钟）扩容，低告警 <45（15 个数据点/15 分钟）缩容。
6. 复制 ALB DNS，在 CloudShell 执行 `for i in {1..200}; do curl -s http://<ALB-DNS>/ > /dev/null & done; wait` 多轮，或执行 `bash generate-load.sh <ALB-DNS> 3`。
7. 观察高告警进入「告警中」、ASG 活动记录、所需容量 4、EC2 4 台「正在运行」、目标组 4 台健康；浏览器多刷新 ALB DNS 看到不同可用区/实例标识。
8. 清理：删除 ASG（等待排空或强制删除）→ 删除 ALB → 删除目标组 → 删除启动模板 → 删除两个安全组。

## 说明

- 2026 使用启动模板（Launch Template），不再使用已弃用的启动配置（Launch Configuration）。
- 压测仅针对本讲 ALB DNS，不要对外部地址发起请求。
- 用量很小，做完记得全部删掉并确认无残留。
- 所有脚本不含真实账号 ID、域名、密钥、凭据或个人隐私。
