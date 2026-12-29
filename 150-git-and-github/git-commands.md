# Git 命令速查表（GitHub 私有仓库实操）

| 命令 | 作用 | 本讲使用场景 |
| :--- | :--- | :--- |
| `git --version` | 确认 Git 客户端已安装 | CloudShell 环境检查 |
| `git clone <HTTPS 地址>` | 把远程仓库复制到本地 | 克隆空的私有仓库 dva-cicd-demo |
| `git status` | 查看工作区与暂存区状态 | 未跟踪、待提交、工作区干净三种状态 |
| `git add -A` / `git add <文件>` | 把变更加入暂存区 | 添加演示文件与 README |
| `git commit -m "<提交信息>"` | 把暂存区内容提交到本地仓库 | 生成可追溯的本地提交 |
| `git log --oneline` | 查看本地提交历史 | 核对刚才的提交记录 |
| `git switch -c <分支名>` | 创建并切换到新分支 | 创建 feature-readme 分支 |
| `git switch <分支名>` | 切换到已有分支 | 切回 main 分支 |
| `git merge <分支名>` | 把指定分支合并到当前分支 | 把 feature-readme 合并进 main |
| `git push -u origin main` | 把本地分支推送到远程仓库并建立跟踪 | 首次推送到 GitHub 私有仓库 |
| `git remote -v` | 查看远程仓库地址 | 核对远程地址（输出属主已脱敏） |

## 状态流转

工作区新建或修改文件，`git status` 显示为未跟踪或已修改；`git add` 后进入暂存区；`git commit` 后进入本地仓库；`git push` 后才同步到 GitHub 远程仓库。

## 安全提醒

- 访问令牌使用细粒度令牌，只授权演示仓库的代码内容读写，有效期设短，实验结束后立刻吊销。
- 令牌只配置在本地凭据存储中（权限六百），不写进命令、脚本、代码或仓库。
- 终端模板用环境变量占位仓库属主，查看远程地址时用 sed 替换成占位词。
