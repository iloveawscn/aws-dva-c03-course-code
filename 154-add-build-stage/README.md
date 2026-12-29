# 154 实操：添加构建阶段 — 配套说明

本目录是学员可见的配套文件：

- `buildspec.yml`：构建规范模板，包含 install、pre_build、build、post_build 四个阶段与 artifacts 产物清单；build 阶段用 `test -f production.txt` 校验标记文件。
- `index-v2.html`：第二版蓝色页面，显示 `VERSION: v2` 与 `Production build completed`。
- `production.txt`：构建校验用标记文件。
- `commands.sh`：CloudShell 中的两次提交推送命令与清理命令参考（仓库属主用环境变量占位，输出用 sed 脱敏）。

## 实验步骤摘要

1. 在 CodeBuild 创建项目 `hol-b10-build`（托管镜像亚马逊 Linux 二零二三、源 GitHub 通过 GitHub App、连接 `hol-b10-github`、仓库 `dva-cicd-demo`、分支 `main`、服务角色 `hol-b10-codebuild-role`、使用默认 `buildspec.yml`、CloudWatch 日志开启）。
2. 在管道 `hol-b10-pipeline` 的源与部署之间添加 build 阶段（AWS CodeBuild，输入 `SourceArtifact`，输出 `BuildArtifact`），再添加 approval 阶段（Manual approval），并把部署动作输入构件改为 `BuildArtifact`。
3. 推送 `buildspec.yml` 与新版 `index.html`（不推 `production.txt`），观察构建在 `test -f production.txt` 处失败，审批与部署不执行，站点仍是 v1。
4. 补推 `production.txt`，观察构建成功并停在手动审批；点审核并批准后部署继续，打开站点端点看到 `VERSION: v2` 蓝色页面。
5. 按顺序全量清理：管道、制品桶（先清空所有版本）、CodeBuild 项目、站点桶（先清空所有版本）、两个 IAM 角色、代码连接，最后删除 GitHub 仓库 `dva-cicd-demo` 并只读复核零残留。
