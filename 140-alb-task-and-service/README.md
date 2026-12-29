# 140 实操：ALB 启动任务与服务 — 配套文件与说明

本目录是学员可见的配套文件：

- `taskdef.json`：Fargate 任务定义参考模板（family `hol-b11-web-task`、`networkMode: awsvpc`、`requiresCompatibilities: [FARGATE]`、`cpu: 256`、`memory: 512`、容器 `web`、镜像 `public.ecr.aws/nginx/nginx:latest`、容器端口 80，执行角色 ARN 用 `<EXEC_ROLE_ARN>` 占位）。
- `commands.sh`：与视频控制台操作等价的 AWS CLI 命令（建集群、注册任务定义、单任务验证、建 IP 目标组与 ALB、建服务、查目标健康、逆序清理与只读复核）。

## 演示流程（2026 中文控制台）

1. **ECS 集群**：Amazon ECS → 集群 → 创建集群 → 名称 `hol-b11-ecs-cluster`，基础设施只保留 Fargate，不勾选 EC2 实例。
2. **任务定义**：任务定义 → 创建新任务定义 → 名称 `hol-b11-web-task`，启动类型 AWS Fargate，Linux X86_64，0.25 vCPU / 0.5 GB，执行角色 `hol-b11-ecs-task-exec`，容器名 `web`，映像 URI `public.ecr.aws/nginx/nginx:latest`，容器端口 80，日志收集删除不启用。
3. **单任务验证**：集群 → 任务 → 运行新任务 → Fargate、任务定义修订 1、默认 VPC 两个默认公有子网、安全组 `hol-b11-ecs-task-sg`、自动分配公有 IP 开启 → 等 RUNNING → 停止任务。
4. **目标组**：Amazon EC2 → 目标组 → 创建目标组 → 目标类型 **IP 地址**、`hol-b11-ecs-tg`、HTTP 80、默认 VPC、健康检查根路径。
5. **ALB**：Amazon EC2 → 负载均衡器 → 创建负载均衡器 → Application Load Balancer、`hol-b11-ecs-alb`、面向互联网、默认 VPC 两个默认公有子网、安全组只选 `hol-b11-ecs-alb-sg`、HTTP 80 转发到 `hol-b11-ecs-tg` → 等状态「活动」。
6. **服务**：ECS 集群 → 服务 → 创建服务 → Fargate、`hol-b11-web-task`、`hol-b11-web-service`、副本 1、默认 VPC 两个子网、`hol-b11-ecs-task-sg`、自动分配公有 IP 开启、选择现有 ALB `hol-b11-ecs-alb` 与现有目标组 `hol-b11-ecs-tg`（容器 `web:80`）。
7. **验证**：目标组「目标」状态 healthy；打开 ALB DNS 域名看到 engine X 默认欢迎页面。
8. **清理**：删除服务（强制）→ 删除 ALB → 删除目标组 → 删除集群 → 取消注册任务定义 → 先删 `hol-b11-ecs-task-sg` 再删 `hol-b11-ecs-alb-sg` → 移除托管策略后删除角色 `hol-b11-ecs-task-exec`。

## 安全、成本与受保护基线

- 两级安全组：ALB 安全组入站 TCP 80 来自 `0.0.0.0/0`；任务安全组入站 TCP 80 只来自 ALB 安全组。
- 任务放在默认 VPC 的公有子网并开启自动分配公有 IP 是为了从公网拉取 Amazon ECR Public 镜像；安全组限制入站，因此任务不直接对公网开放。
- 不创建 NAT 网关、不创建 EC2 实例；Fargate 任务 0.25 vCPU / 0.5 GB、ALB 与公网 IPv4 按小时计费，实际费用以账户账单为准，录完立即清理。
- **绝不触碰**受保护基线：`ecsTaskExecutionRole`、`AWSServiceRoleForECS`、`ASG1`、`LT1`、`TG-ALB`、`TG-NLB`、默认安全组等；本讲只用 `hol-b11-ecs-*` 命名资源。
- 任务定义、集群、服务、ALB 与安全组均通过控制台或 `cleanup.py` 清理；兜底脚本默认 dry-run，加 `--execute` 才删除。
