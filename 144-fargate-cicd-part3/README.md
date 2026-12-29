# 144 Fargate 蓝绿 CI-CD 流水线（三）：创建 Fargate 集群与蓝绿服务

本目录为第三部分实操配套代码。前置条件：第二部分已注册任务定义 `hol-fg-task`、建好 ALB `hol-fg-alb`、蓝绿目标组 `hol-fg-tg-blue` / `hol-fg-tg-green` 与安全组 `hol-fg-alb-sg` / `hol-fg-task-sg`，镜像已在 ECR `hol-fg-nginx`。

## 文件说明

| 文件 | 用途 |
| :--- | :--- |
| `create-service.json` | 服务创建参数模板：`deploymentController.type` 固定为 `CODE_DEPLOY`，初始只挂蓝目标组，期望任务数 1，公有 IP 启用，健康检查宽限期 60 秒 |
| `render_inputs.py` | 自动查出蓝目标组 ARN、默认 VPC 两个不同可用区的默认公有子网、任务安全组 ID 与当前最新任务定义 `family:revision`，生成 `create-service.ready.json` |
| `commands.sh` | CloudShell 解压、渲染、`create-service` 与 `describe-services` 命令 |
| `prep_part3.py` | 前置资源只读预检 + 生成 `/tmp/hol-fg-upload/part3-cloudshell.zip`（`--apply`） |
| `verify_state.py` / `prep_common.py` / `cleanup.py` / `cleanup.sh` | 状态核对与兜底清理工具 |

## 服务参数里的关键考点

1. **部署控制器 `CODE_DEPLOY`**：默认滚动部署是 `ECS` 控制器。要走 CodeDeploy 蓝绿部署，建服务时必须把 `deploymentController.type` 设为 `CODE_DEPLOY`；创建之后不能改控制器类型，选错只能删服务重建。
2. **`loadBalancers` 只写一个目标组**：创建时只挂当前承载生产流量的蓝目标组 `hol-fg-tg-blue`，`containerName` 为 `sample-website`，`containerPort` 为 80。后续新旧任务集的轮换由 CodeDeploy 管理。
3. **蓝绿切换期间任务数会短暂翻倍**：`desiredCount` 为 1 是稳定态任务数；替换任务集拉起时新旧会短暂并存。
4. **网络与出网**：`awsvpc` 网络模式下任务获得独立弹性网卡。默认 VPC 公有子网配合 `assignPublicIp: ENABLED` 可经互联网网关直接访问 ECR，省去 NAT 网关的小时费和流量费；若把任务放进私有子网，则需要 NAT 网关，或配置 ECR `ecr.dkr`/`ecr.api` 接口终端节点与 S3 网关终端节点才能拉取镜像。
5. **Fargate 集群只是逻辑分组**：在 2026 新版 ECS 控制台创建集群时，基础设施只勾选「AWS Fargate」，不要勾「Amazon EC2 实例」（后者会自动生成 CloudFormation 栈与自动扩缩组，属于 EC2 启动类型路线）。
6. **部署熔断（circuit breaker）不适用于 CodeDeploy 控制器**：它只对 ECS 滚动更新生效；CodeDeploy 蓝绿的失败保护由 CodeDeploy 自己的自动回滚配置负责。

## 执行顺序

1. 运行 `python3 prep_part3.py --apply` 生成上传压缩包。
2. ECS 控制台「集群」→「创建集群」：名称 `hol-fg-cluster`，基础设施只保留「AWS Fargate」，创建并等状态为「活动」。
3. CloudShell 上传 `part3-cloudshell.zip`，按 `commands.sh` 的 `cs_part3` 执行解压、渲染与创建服务。
4. 验证：ECS 集群服务详情看到 1 个任务正在运行、部署控制器为 CodeDeploy → EC2 蓝目标组看到 1 个健康目标、绿目标组仍为空 → 浏览器用 HTTP 访问 ALB 的 DNS 名称（80 端口）看到 `VERSION: v1` 网页。

## 环境保留与清理顺序

后面搭流水线还要继续用这套集群、服务、ALB 和目标组，做完本段**不要删除**。如果练习间隔很长想先省钱，顺序为：删除 ECS 服务 `hol-fg-service` 并等服务消失 → 删除集群 `hol-fg-cluster` → 删除 ALB `hol-fg-alb` → 删除两个目标组 → 删除两个 `hol-fg-` 安全组（先任务安全组后 ALB 安全组）→ ECR 仓库与构建机可按需保留或一并清理。

Fargate 任务、ALB 和公网 IPv4 按使用时长计费，用量很小，整套实验做完后记得按顺序全部删掉。
