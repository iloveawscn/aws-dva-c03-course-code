# 157 Fargate 蓝绿 CI-CD 流水线（五）：触发蓝绿更新、回滚机制与全环境清理

本目录为第五部分（收尾部分）实操配套代码。前置条件：第四部分的流水线已完整跑通一次蓝绿部署——当前生产端口 80 已从蓝目标组 `hol-fg-tg-blue` 切到绿目标组 `hol-fg-tg-green`，两个监听器（80、8080）均指向绿目标组，旧蓝任务集已在 5 分钟倒计时结束后终止。

## 文件说明

| 文件 | 用途 |
| :--- | :--- |
| `index-v2.html` | 第二版网页（绿色主题，大字 `VERSION: v2`），替换构建目录里的 `index.html` 后构建第二版镜像 |
| `index.html` / `Dockerfile` | 第一版网页与构建定义，便于对照两版镜像差异 |
| `build-push.sh` | 构建机一键构建并推送版本标签与 `latest`（`bash build-push.sh v2`） |
| `commands.sh` | 构建机第二版镜像构建推送命令 + CloudShell 只读状态核对命令 |
| `prep_part5.py` | 开录前只读核对：上一次部署已完成、80 端口确实指向绿目标组、服务期望与运行任务均为 1、构建机在运行；`--wait` 只读轮询等待上一次部署收尾 |
| `verify_state.py` / `prep_common.py` | 状态核对与公共函数 |
| `cleanup.py` / `cleanup.sh` | 兜底清理与零残留核对 |

## 蓝绿更新关键原理（本讲会逐一在画面上验证）

1. **环境颜色与应用版本号是两回事**：第四部分跑完后，流量在「绿目标组」（环境色），跑的应用仍是 `VERSION: v1`（应用版本）。第五部分推入 `v2` 新镜像后，替换任务集会回到蓝目标组承载流量，因此你会看到**生产 80 端口从绿组切回蓝组，同时网页大字从 v1 变成 v2**。
2. **为什么不需要先删 ECR 里的镜像**：对同一份内容原样重推，镜像摘要不变，不一定会形成有效的新版本变更；而真正构建一份内容不同的镜像（新摘要）推到 `latest` 标签，ECR 会产生推送事件（经 EventBridge 规则）触发 CodePipeline 的 ECR 源动作。删线上正在引用的镜像反而多余。
3. **标签不可变性的边界**：仓库默认 `MUTABLE`（可变），所以 `latest` 可以指向新摘要；若仓库设为 `IMMUTABLE`（不可变），覆盖同名 `latest` 会被拒绝，这也是正式环境推荐版本化不可变标签的原因。
4. **测试端口 8080 的预览作用**：部署第 1 步拉起替换任务集、第 2 步重定向测试流量时，CodeDeploy 把测试监听器（8080）规则临时指向替换目标组（本轮为蓝组），此时访问 `:8080` 已能看到 `VERSION: v2`，而生产 80 端口仍指向原目标组（绿组）显示 `VERSION: v1`。第 3 步重定向生产流量后，80 与 8080 都指向新的生产目标组。
5. **「未使用」目标状态的含义**：切换完成后，旧目标组不再被任何监听器规则引用，ALB 不再向它分发流量也不再按该目标组规则做健康检查，控制台目标状态显示「未使用」（unused）；旧任务本身在第 4 步「终止前等待」（本实验 5 分钟）内仍存活，所以可以随时秒级回滚，到第 5 步才被终止。
6. **回滚**：在 CodeDeploy 部署详情页点「停止并回滚部署」，会把流量切回原任务集，无需重新构建镜像。本讲镜头里只演示按钮与确认弹窗并点「取消」，让验证通过的新版本自然完成第 5 步。

## 终局全量清理顺序（严格按依赖先后）

1. **CodePipeline**：删除管道 `hol-fg-pipeline`（管道管理的 EventBridge 触发规则随之清理；S3 制品桶不随管道自动删）。
2. **CodeDeploy**：确认无进行中的部署后，先删部署组 `hol-fg-dg`，再删应用程序 `hol-fg-app`。
3. **ECS**：删除服务 `hol-fg-service` 并等服务状态消失、任务终止 → 删除空集群 `hol-fg-cluster`。
4. **ALB 与目标组**：先删 ALB `hol-fg-alb` 并等删除完成（监听器没了才能删目标组）→ 再删目标组 `hol-fg-tg-blue`、`hol-fg-tg-green`。
5. **安全组**：先删 `hol-fg-task-sg`（它的入站规则引用了 ALB 安全组），再删 `hol-fg-alb-sg` 与 `hol-fg-build-sg`。若提示还被弹性网卡使用，等十几秒刷新再删。
6. **ECR**：删除存储库 `hol-fg-nginx`（含镜像需勾选强制删除）。区分「删仓库里的某个镜像」与「删整个存储库」。
7. **IAM 角色**：删除 `hol-fg-codedeploy-role`、构建机角色 `hol-fg-build-role`（及其实例配置文件 `hol-fg-build-profile`）与流水线自动创建的服务角色 `AWSCodePipelineServiceRole-...-hol-fg-pipeline`。保留共享的 `ecsTaskExecutionRole` 和 `AWSServiceRoleForECS` 不删。
8. **构建机与日志组**：终止构建机 `hol-fg-build`（根卷随终止删除，不保留独立卷与弹性公网 IP）；删除 CloudWatch 日志组 `/ecs/hol-fg`。
9. **S3 制品桶**：只删除本管道 `artifactStore.location` 指向的那个制品桶（`cleanup.py` / `cleanup.sh` 在删管道前自动读取桶名，清空所有对象版本后删桶），绝不碰其他桶。
10. **外部仓库（可选）**：GitHub 上的私有仓库 `ecs-lab` 不产生 AWS 费用；确认不再需要时到 GitHub 仓库 Settings → General → Danger Zone 删除，操作前核对仓库名。同时在 GitHub 账户 Settings → Developer settings → Personal access tokens 里吊销本次实验用的细粒度令牌。CodeConnections 连接本身不产生独立小时费，可保留给后续实验或手动删除。

受保护的默认 VPC、`AWS-COURSE` VPC、`hol-cli-overview-role`、`RDSOSMetrics`、`alias/my-env-key-test`、OAC `E5DQBIJNR9FFT`、`aws-lab-ops` 全程不改动。跑完可在 CloudShell 执行只读核对确认无残留。所有云资源按实际使用计费，用量很小，做完记得全部删掉。
