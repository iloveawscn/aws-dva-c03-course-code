# 150 实操：Git 与 GitHub — 配套命令与说明

本目录是学员可见的配套文件：

- `commands.sh`：CloudShell 中从克隆到推送的完整命令流程，仓库属主用环境变量占位，远程地址输出用 sed 脱敏。
- `git-commands.md`：Git 常用命令速查与状态流转说明。
- `setup_git_credentials.sh`：镜头外凭据配置模板，用 read -rs 读入细粒度访问令牌并写入权限六百的本地凭据文件，不打印令牌。

## 演示流程

1. 在 GitHub 新建私有仓库 `dva-cicd-demo`，不勾选任何初始化选项。
2. 在 CloudShell 执行 `source ~/.lab-gh-env`，克隆仓库到 `~/dva-cicd-demo`。
3. 创建 `code_file.py` 与 `test_file.txt`，观察 `git status` 未跟踪状态。
4. `git add -A`、`git commit`、`git log`，再创建 `feature-readme` 分支写入 `README.md`，合并回 `main` 后用 `git push` 推送到 GitHub。
5. 回到仓库页面刷新确认文件与提交信息。

## 安全与清理

- 访问令牌使用细粒度令牌，只授权 `dva-cicd-demo` 单仓库的代码内容读写，有效期设短，实验结束后立刻吊销。
- 令牌只存本地凭据文件（权限六百），不进入命令、脚本、代码或仓库。
- 本讲不创建 AWS 资源；单独练完在 GitHub 仓库设置页删除 `dva-cicd-demo` 即可。
