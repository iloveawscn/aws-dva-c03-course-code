# 152 实操：创建流水线与应用 — 配套说明

本目录是学员可见的配套文件：

- `index.html`：第一版静态页面，绿色卡片，显示 `VERSION: v1`。
- `commands.sh`：把 `index.html` 复制进仓库并提交推送到 main 分支的 CloudShell 命令（仓库属主用环境变量占位，输出用 sed 脱敏）。

## 实验要求（在东京区域中文控制台）

1. 已有 GitHub 私有仓库 `dva-cicd-demo`（来自 150 的 Git 练习）与可用的 GitHub App 代码连接 `hol-b10-github`。
2. 已预置开启静态网站托管的站点桶 `hol-b10-site-*`、开启版本控制的制品桶 `hol-b10-artifacts-*` 与最小权限管道角色 `hol-b10-pipeline-role`。
3. 在 CodePipeline 创建第二代管道 `hol-b10-pipeline`：源阶段选 GitHub（通过 GitHub App）、连接 `hol-b10-github`、仓库 `dva-cicd-demo`、分支 `main`、输出构件 `SourceArtifact`；跳过构建阶段；部署提供者选 Amazon S3、输入构件 `SourceArtifact`、目标桶选站点桶，并勾选部署前提取文件。
4. 把 `index.html` 提交推送到 main 分支，等待管道自动执行成功，然后打开站点桶的静态网站端点验证 `VERSION: v1` 页面。

## 清理提示

单独练习本讲时，按顺序删除：管道 `hol-b10-pipeline`、清空并删除制品桶（从管道配置的制品存储位置读取）与站点桶、删除角色 `hol-b10-pipeline-role`、删除连接 `hol-b10-github`。若继续 154 的构建阶段练习，保留上述资源不删，由 154 收尾统一清理。
