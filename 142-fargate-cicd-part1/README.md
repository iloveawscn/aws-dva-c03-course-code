# 142 Fargate 蓝绿 CI-CD 流水线（一）：构建网页镜像并推送到 ECR

本目录为第一部分实操配套代码。目标：用 Docker 构建一个带版本标识的网页服务镜像，推送到 Amazon ECR 私有仓库 `hol-fg-nginx`，供后续任务定义与蓝绿流水线引用。

## 文件说明

| 文件 | 用途 |
| :--- | :--- |
| `Dockerfile` | 基础镜像取自亚马逊容器镜像公共库 `public.ecr.aws/docker/library/nginx:alpine`，复制首页到容器目录并暴露 80 端口；不走 Docker Hub 可避免公共镜像匿名拉取限流 |
| `index.html` | 第一版网页（蓝色主题，大字显示 `VERSION: v1`） |
| `index-v2.html` | 第二版网页（绿色主题，大字显示 `VERSION: v2`），第五部分构建新版本时使用 |
| `build-push.sh` | 构建机上一键构建、登录并推送版本标签与 `latest` 标签的脚本（`docker login` 只登录到仓库域名，不带仓库路径） |
| `ecr-push-policy.json` | 构建机实例角色的最小权限策略模板：登录令牌权限 + 仅针对本实验单个镜像仓库的推拉权限（`<REPO_ARN>` 由准备脚本替换） |
| `commands.sh` | 终端命令清单（CloudShell 段与构建机终端段），直接复制执行，不必手敲长命令 |
| `prep_part1.py` | 镜头外预置与预检：默认只读 `--check`；`--apply` 幂等准备共享任务执行角色、服务相关角色、日志组 `/ecs/hol-fg` 与构建机 `hol-fg-build`（t3.micro） |
| `verify_state.py` | 只读核对当前实验资源状态，输出不含账号编号与角色地址长串 |
| `prep_common.py` | 准备脚本公共函数与受保护资源基线记录（只在本地 `/tmp/hol-fg-state/` 落盘，不进仓库） |
| `cleanup.py` | Python 兜底清理（默认 dry-run，加 `--execute` 才真正删除，严格按依赖顺序） |
| `cleanup.sh` | 纯 AWS CLI 兜底清理脚本（默认 dry-run，加 `--execute` 才真正删除） |

## 两种方式准备构建环境

- **方式 A（跟随课程录制，由脚本预置构建机）**：在具备实验权限的电脑上运行
  `python3 prep_part1.py --region ap-northeast-1 --apply`
  脚本会在默认 VPC 启动一台 `t3.micro`（Amazon Linux 2023），自动安装并启动 Docker、创建只属于本仓库的最小权限实例角色，并把 `Dockerfile`、两版网页和 `build-push.sh` 写到构建机的 `~/app/` 目录。
- **方式 B（完全手动自建，理解每个步骤）**：
  1. 在 EC2 控制台启动一台 Amazon Linux 2023 `t3.micro`，放默认 VPC 公有子网并自动分配公有 IP；
  2. 创建 IAM 角色（信任实体 EC2），把 `ecr-push-policy.json` 中的 `<REPO_ARN>` 换成当前账号本仓库的 ARN 后作为内联策略挂上，实例配置文件选这个角色；注意 `ecr:GetAuthorizationToken` 按要求作用于 `*`，其余推拉动作只限这一个仓库；
  3. 安全组只放行 22 端口给你自己的公网地址（或直接通过 EC2 Instance Connect 连接）；
  4. 连接实例后执行 `sudo dnf install -y docker`、`sudo systemctl enable --now docker`、`sudo usermod -aG docker ec2-user`，重新登录终端后生效；
  5. 把 `Dockerfile`、`index.html` 上传到 `~/app/`。

## 本讲上镜执行顺序

1. CloudShell 创建仓库 `hol-fg-nginx`（命令见 `commands.sh` 的 `cloudshell_part`）。
2. EC2 实例列表选中 `hol-fg-build`，点「连接」→「EC2 Instance Connect」，用户 `ec2-user` 连接。
3. 在终端按 `commands.sh` 的 `build_host_part` 顺序执行：确认 cloud-init 与 Docker 就绪 → 查看 `Dockerfile` → 构建 `v1`/`latest` 标签镜像 → 查看镜像列表 → 登录 ECR（标准输入密码，不带仓库路径）→ 推送两个标签。
4. 回到 ECR 控制台「存储库」→ `hol-fg-nginx` 核对 `v1` 与 `latest` 指向同一个镜像摘要。

## 清理与成本说明

- 本讲创建的 ECR 镜像仓库和构建机都要留给后续部分继续使用；如果单独练习后不再继续，按顺序清理：终止构建机 → 删除 ECR 仓库（带镜像删除需强制确认）→ 删除构建机专用安全组、实例配置文件和角色（共享的 `ecsTaskExecutionRole` 与 ECS 服务相关角色保留不删）。
- 兜底清理：`bash cleanup.sh --execute` 或 `python3 cleanup.py --execute`（不加 `--execute` 只打印计划）。脚本只动本实验 `hol-fg-` 命名资源，绝不修改默认 VPC、`AWS-COURSE` VPC 或任何预置保护资源。
- 容器任务、负载均衡器、构建机和公网 IPv4 都会按使用时长产生费用。整套实验单次镜像很小、占用时间短，用量很小，做完记得全部删掉并确认无残留。
