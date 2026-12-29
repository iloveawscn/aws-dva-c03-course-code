# 143 Fargate 蓝绿 CI-CD 流水线（二）：注册任务定义与创建双监听器 ALB

本目录为第二部分实操配套代码。前置条件：第一部分已把网页镜像推入 ECR 仓库 `hol-fg-nginx`（标签 `v1`、`latest`）。

## 文件说明

| 文件 | 用途 |
| :--- | :--- |
| `taskdef.json` | 任务定义模板：任务执行角色用 `<EXECUTION_ROLE_ARN>` 占位、镜像用 `<ECR_IMAGE_URI>` 占位；CPU 256（零点二五核）、内存 512、网络模式 `awsvpc`、只兼容 `FARGATE`、容器名 `sample-website`、容器与主机端口均为 80、日志组 `/ecs/hol-fg` |
| `render_inputs.py` | 在 CloudShell 自动查出当前账号执行角色 ARN、拼接 ECR 镜像地址并渲染生成 `taskdef.ready.json`，不打印账号编号 |
| `commands.sh` | CloudShell 解压、渲染、注册任务定义与读回校验的完整命令 |
| `prep_part2.py` | 预检前置镜像与防重名检查；`--apply` 生成 `/tmp/hol-fg-upload/part2-cloudshell.zip` 供页面「上传文件」一次上传 |
| `verify_state.py` / `prep_common.py` | 只读状态核对与公共基线函数 |
| `cleanup.py` / `cleanup.sh` | 幂等兜底清理（默认 dry-run，`--execute` 执行） |

## 为什么用两个安全组、两个 IP 目标组

- **ALB 安全组 `hol-fg-alb-sg`**：入站放行 HTTP 80 与自定义 TCP 8080（来源 `0.0.0.0/0`），挂在负载均衡器上。演示为方便外部访问网页放开来源，生产环境应按真实网段收紧。
- **任务安全组 `hol-fg-task-sg`**：入站只放行 HTTP 80，来源选安全组 `hol-fg-alb-sg`（不直接对公网开放容器端口），出站默认放行以便拉取 ECR 镜像和写日志。
- **目标组 `hol-fg-tg-blue`（蓝目标组）与 `hol-fg-tg-green`（绿目标组）**：
  - 目标类型必须选「IP 地址」（Fargate `awsvpc` 网络模式下每个任务有自己的弹性网卡 IP；默认「实例」类型不能用于本场景）。
  - 两个目标组的协议端口都选 HTTP **80**，因为容器实际监听的是 80。负载均衡器的第二个监听器端口是 **8080**，监听器端口和目标组端口是两回事。
  - 注册目标这一步先不添加任何目标，留空直接创建，稍后 ECS 服务会自动注册。
- **监听器初始规则**：HTTP 80 转发到 `hol-fg-tg-blue`，HTTP 8080 初始也转发到 `hol-fg-tg-blue`（初始只有蓝环境在运行）。后面接入 CodeDeploy 蓝绿部署后，测试监听器规则会在部署测试阶段自动指向替换目标组。

## 注册任务定义（CloudShell）

1. 运行 `python3 prep_part2.py --apply`（或在本地把 `taskdef.json` 与 `render_inputs.py` 打成 zip 上传）生成上传压缩包。
2. CloudShell 菜单「操作 / Actions」→「上传文件」，选择 `part2-cloudshell.zip`（打包成一个压缩包一次传，避免短时间连续上传触发限流）。
3. 按 `commands.sh` 中的 `cs_part2` 执行：解压 → 运行渲染脚本生成 `taskdef.ready.json` → `aws ecs register-task-definition` 注册 → `describe-task-definition` 核对摘要。
4. 到 ECS 控制台「任务定义」打开 `hol-fg-task` 最新修订版，确认执行角色、`sample-website` 容器名、镜像来自本账号 ECR、端口 80、CPU/内存与网络模式。

## 清理顺序

本段资源留给第三部分继续使用。若单独清理本段，顺序为：先删负载均衡器 `hol-fg-alb` → 再删目标组 `hol-fg-tg-blue`、`hol-fg-tg-green` → 先删任务安全组 `hol-fg-task-sg` 再删 ALB 安全组 `hol-fg-alb-sg`（先删规则里引用别人的那一方）→ 删除任务定义修订版（注销 `deregister-task-definition` 可选；要彻底删除用 `aws ecs delete-task-definition`）→ 不动默认 VPC 和共享角色。

容器任务与负载均衡器会持续计费，用量很小，做完记得全部删掉并确认无残留。
