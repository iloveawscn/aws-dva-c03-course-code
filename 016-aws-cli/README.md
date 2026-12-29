# 016 安装 AWS CLI — 演示素材与清理脚本

品牌：**顶云AWS爱好者**。本目录对应 `016` 实操课「安装 AWS CLI」：在 Ubuntu 24.04 LTS EC2 实例上从零安装 AWS CLI 第二版，验证版本与帮助入口，最后用 `aws s3 ls` 观察无凭证报错。

## 文件清单

- `awscli-install-commands.sh`：Ubuntu 24.04 LTS 实例内的命令清单（未安装确认 → snap 安装 → 版本验证 → 帮助入口 → 无凭证报错）。
- `cleanup.sh`：按实例名 `hol-cli-install` 终止演示实例并等待终止终态；只处理该演示实例。
- `README.md`：本说明。

## 控制台对应步骤（中文界面）

1. EC2「启动实例」→ 名称 `hol-cli-install` → 镜像 Ubuntu 24.04 LTS（免费层资格）→ 类型 `t3.micro` → 密钥对选「继续操作而不使用密钥对」→ 默认 VPC → 自动分配公有 IP 启用 → 防火墙允许 SSH 22 端口 → 启动实例。
2. 等实例状态「运行中」且状态检查通过 → 选中实例「连接」→ `EC2 Instance Connect` → 用户名 `ubuntu` → 连接。
3. 终端执行 `aws --version`（预期找不到命令）→ `sudo snap install aws-cli --classic` → `aws --version`（预期 `aws-cli/2` 开头）→ `AWS_PAGER="" aws --help | head -20`。
4. 执行 `aws s3 ls`（预期 `Unable to locate credentials`）。
5. 清理：EC2 选中 `hol-cli-install` →「实例状态」→「终止实例」→ 等待「已终止」；确认根卷随实例删除、公有 IP 释放。

## 其他平台安装说明

- **Amazon Linux 2023**：已预装 AWS CLI 第二版，无需安装。
- **Windows**：从 AWS 官方安装页面下载 MSI，双击安装，完成后重新打开命令提示符或 PowerShell，执行 `aws --version` 验证。
- **macOS**：从 AWS 官方安装页面下载 PKG，双击按提示安装，执行 `aws --version` 验证。

## 回退路径（snap 不可用时）

如果 Ubuntu 24.04 LTS 实例的 snapd 不可用或 `aws-cli` 包拉取失败，可改用 AWS 官方文档的 Linux 压缩包安装方式：按官方安装页获取最新下载命令得到 `awscliv2.zip` → `unzip awscliv2.zip` → `sudo ./aws/install` → `aws --version`。

## 预期输出

| 步骤 | 命令 | 预期 |
| :--- | :--- | :--- |
| 未安装确认 | `aws --version` | `command not found`（或等效「找不到命令」） |
| 安装 | `sudo snap install aws-cli --classic` | 安装完成，约数十秒 |
| 版本验证 | `aws --version` | `aws-cli/2.x.x ...` |
| 帮助入口 | `AWS_PAGER="" aws --help \| head -20` | 出现用法、选项与可用服务列表 |
| 无凭证验证 | `aws s3 ls` | `Unable to locate credentials` |

## 成本与清理

- 仅 1 台 t3.micro Ubuntu 实例运行约 15 分钟，免费额度内 $0；公有 IPv4 与 8 GiB gp3 根卷按分钟折算均不到 $0.01。
- 实验结束后必须终止实例并确认「已终止」；根卷随实例删除，公有 IPv4 释放。`cleanup.sh` 只处理 `hol-cli-install` 演示实例。
- 本讲不涉及 IAM 用户、访问密钥、S3 存储桶或快照；交付文件不含真实账号 ID、密钥或外部网址。
