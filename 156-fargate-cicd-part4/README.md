# 156 Fargate 蓝绿 CI-CD 流水线（四）：GitHub、CodeDeploy 与双源 CodePipeline

本目录为第四部分实操配套代码。目标：把任务定义与 AppSpec 编排文件放进 GitHub 仓库，建好 CodeDeploy 应用与蓝绿部署组，再用 CodeConnections 接 GitHub、加上 ECR 镜像源，组成一条双触发源的 CodePipeline 蓝绿流水线。

## 文件说明

| 文件 | 用途 |
| :--- | :--- |
| `taskdef-pipeline.json` | 提交进 GitHub 的 `taskdef.json` 模板：`image` 固定为占位文本 `<IMAGE1_NAME>`，由流水线部署动作替换为真实镜像 URI；执行角色地址由渲染脚本按当前账号填好（若留 `<ACCOUNT_ID>` 原样进仓库，CodePipeline 注册任务定义会报角色地址无效） |
| `appspec.yaml` | ECS 蓝绿应用规格（AppSpec）文件：`TargetService` / `AWS::ECS::Service` / `TaskDefinition: <TASK_DEFINITION>`（由流水线替换为新任务定义地址）/ `ContainerName: "sample-website"` / `ContainerPort: 80`。容器名和端口必须与任务定义完全一致 |
| `buildspec.yml` | 可选参考文件，本实验流水线**跳过构建阶段**，不会读取它。若日后改用 CodeBuild 自动构建镜像，可开启特权模式后参考此文件 |
| `commands.sh` | CloudShell 中克隆、解压、渲染、提交、推送及远端指针比对的完整命令 |
| `prep_part4.py` | 前置环境、监听器指向蓝组、CodeConnection 可用状态与重名检查；`--apply` 生成上传压缩包 `/tmp/hol-fg-upload/part4-cloudshell.zip` |
| `render_inputs.py` | `--part 4` 把真实执行角色 ARN 填入仓库 `taskdef.json` 并保留 `<IMAGE1_NAME>`，同时复制 `appspec.yaml` |
| `verify_state.py` / `prep_common.py` / `cleanup.py` / `cleanup.sh` | 状态核对与兜底清理 |

## 2026 关键事实

1. **代码源不用 CodeCommit**：CodeCommit 已于 2024-07 对新客户关闭，新账户无法创建 CodeCommit 仓库。本系列用 GitHub + CodeConnections（原 CodeStar Connections / GitHub App 授权连接）。其他可选源有 S3（配合事件触发）、GitLab、Bitbucket 等。
2. **CodeConnections 与 Git 推送凭据是两回事**：
   - CodeConnections 给 CodePipeline 提供读取 GitHub 仓库的授权（GitHub App 方式），由使用者在弹窗中完成 OAuth 与双重验证；实操前建议提前完成授权使连接处于「可用」状态，切勿在脚本或配置中明文写入账户密码。
   - CloudShell 里的 `git push` 需要独立凭据。本实验建议用细粒度个人访问令牌（Fine-grained PAT，只对 `ecs-lab` 这一个仓库开放 Contents 读写、有效期设 1 天），在非展示的预备会话里配入 `git credential.helper store`，并先设好 `git config user.name` / `user.email`、用 `GIT_TERMINAL_PROMPT=0 git push --dry-run` 确认不会弹出用户名密码提问。避免在镜头里粘贴密码，避免使用权限过大的 Classic 长期令牌。实验结束后及时吊销该令牌。
   - **可直接复制的镜头外配置命令模板**（`read -rs` 隐藏输入，不回显到屏幕或历史记录）：
     ```bash
     git config --global user.name "<YOUR_GITHUB_USERNAME>"
     git config --global user.email "<YOUR_EMAIL>"
     git config --global credential.helper store
     read -rs -p "Paste GitHub PAT: " GH_PAT && echo
     printf "https://%s:%s@github.com\n" "<YOUR_GITHUB_USERNAME>" "$GH_PAT" > ~/.git-credentials
     chmod 600 ~/.git-credentials
     unset GH_PAT
     ```
3. **GitHub 仓库设为私有（Private）**：仓库里的 `taskdef.json` 含有真实执行角色 ARN（带账号编号），设为私有仓库避免公开暴露；CodeConnections 的 GitHub App 对私有仓库授权方式与公开仓库一致。仓库名 `ecs-lab`，默认分支 `main`，新建时**不要勾选初始化 README**（保持完全空仓库，第一次推送无需先合并）。
4. **自定义管道 V2 向导只有源、构建、部署等配置步骤**：构建阶段点「跳过构建阶段」（镜像已经在仓库外构建好并推入 ECR）；没有独立的「跳过测试阶段」按钮页，直接进部署阶段。管道类型保持默认 **V2**（按操作执行时长计费，支持触发器与发布安全选项；V1 按活动管道计费）。
5. **部署配置选一次全切 `CodeDeployDefault.ECSAllAtOnce`**：不分批做金丝雀百分比，蓝绿阶段顺序清爽：部署替换任务集 → 测试流量重定向 → 生产流量重定向 → 终止前等待 → 终止原任务集。原任务集终止前等待时间默认 60 分钟，演示改为 **5** 分钟。
6. **为什么要两次编辑管道**：
   - 第一次编辑给源（Source）阶段「添加动作」：Amazon ECR 源，仓库 `hol-fg-nginx`，标签 `latest`，输出构件名 `MyImage`（注意 I 大写）。
   - 第二次编辑是改部署阶段现有动作（点现有部署动作上的「编辑」，**不要**点「添加动作」）：输入构件加上 `MyImage`，「包含映像详情的输入构件」选 `MyImage`，「占位符文本」填 `IMAGE1_NAME`（不带尖括号；流水线据此替换文件中的 `<IMAGE1_NAME>`）。
   - 先建骨架再补源时，首次自动执行会在部署动作失败，属预期现象；两次保存都先改完整，最后手动点一次「释放更改」即可。

## 清理补充

- 删除顺序：先删 CodePipeline 管道 `hol-fg-pipeline`，再删 CodeDeploy 部署组 `hol-fg-dg`，最后才能删 CodeDeploy 应用 `hol-fg-app`（应用下还有部署组时不能删应用）。
- CodePipeline 制品桶不会随管道自动删除：删管道前先记录 `aws codepipeline get-pipeline --name hol-fg-pipeline` 返回的 `artifactStore.location` 桶名，`cleanup.py` / `cleanup.sh` 已自动只针对这个精确桶名清空版本并删桶，绝不动其他存储桶。
- IAM 角色清理：删除 `hol-fg-codedeploy-role` 与向导自动创建的 `AWSCodePipelineServiceRole-...-hol-fg-pipeline` 服务角色（共享的 `ecsTaskExecutionRole` 不删）。

所有云资源按实际使用计费，用量很小，整套实验做完记得全部删掉并确认无残留。
