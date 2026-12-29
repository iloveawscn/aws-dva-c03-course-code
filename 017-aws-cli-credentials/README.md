# 017 配置 AWS CLI 凭证 — 演示素材、安全提示与清理脚本

品牌：**顶云AWS爱好者**。本目录对应 `017` 实操课「配置 AWS CLI 凭证」：在 Amazon Linux 2023 EC2 实例上用 `aws configure` 配置演示 IAM 用户的访问密钥，验证认证通过但未授权、附加只读策略后成功，并查看 `.aws` 目录下明文凭证文件，最后清理密钥与实例。

## 文件清单

- `aws-configure-commands.sh`：实例端命令清单与预期结果（不含真实密钥）。
- `sample-credentials.template`：`config` / `credentials` 文件结构脱敏模板（`<ACCESS_KEY_ID>`、`<SECRET_ACCESS_KEY>` 等占位符，不是真实凭证）。
- `cleanup.sh`：删除 `hol-cli-creds-user` 名下全部访问密钥（停用 → 删除 → 轮询清零）并终止 `hol-cli-creds` 实例；只处理固定演示名。
- `README.md`：本说明。

## 凭证安全红线

- 本目录所有示例与模板均仅使用占位符，不包含任何真实账号 ID、访问密钥、秘密访问密钥或个人信息。
- 请务必使用专用演示 IAM 用户练习；秘密访问密钥创建后仅此一次可见，切勿提交到公开仓库或截图外传。
- 实验完成后请及时执行：实例端 `rm -rf ~/.aws` → IAM 停用并删除访问密钥 → 终止实例 → 复核密钥列表为空、无实例残留。

## 控制台对应步骤（中文界面）

1. IAM「用户」→ `hol-cli-creds-user` →「安全凭证」→「创建访问密钥」→ 使用场景「命令行界面」→「了解并继续」→「创建访问密钥」→ 成功页（妥善保管密钥，切勿外泄）。
2. EC2「启动实例」→ 名称 `hol-cli-creds` → Amazon Linux 2023（免费层资格）→ `t3.micro` →「继续操作而不使用密钥对」→ 默认 VPC、自动分配公有 IP、SSH 22 端口；**不附加 IAM 实例配置文件** → 启动并等待「运行中 + 状态检查通过」。
3. 实例「连接」→ EC2 Instance Connect（默认用户 `ec2-user`）→ `aws s3 ls`（预期 `Unable to locate credentials`）。
4. `aws configure` → 访问密钥 ID → 秘密访问密钥（输入时不回显）→ 区域 `ap-northeast-1` → 输出格式 `json` → `aws s3 ls`（预期 `AccessDenied`）。
5. IAM `hol-cli-creds-user`「权限」→「添加权限」→「直接附加策略」→ `AmazonS3ReadOnlyAccess` → 添加 → 终端 `aws s3 ls`（空输出、退出码 0 即成功）。
6. 终端 `ls -la ~/.aws`、`cat ~/.aws/config`、`cat ~/.aws/credentials`（切勿泄露密钥内容）。
7. 清理：`rm -rf ~/.aws` → `aws s3 ls` 回到无凭证 → IAM 停用并删除访问密钥（输入确认短语）→ EC2 终止 `hol-cli-creds`。

## 预期结果

| 阶段 | 命令 | 预期 |
| :--- | :--- | :--- |
| 配置前 | `aws s3 ls` | `Unable to locate credentials` |
| 配置后（无策略） | `aws s3 ls` | `AccessDenied` / `Access Denied` |
| 附加只读策略后 | `aws s3 ls` | 空输出、退出码 0（成功） |
| 配置文件 | `cat ~/.aws/config` | `region = ap-northeast-1`、`output = json` |
| 凭证文件 | `cat ~/.aws/credentials` | `aws_access_key_id` 与 `aws_secret_access_key`（注意保护，切勿外泄） |
| 清除后 | `rm -rf ~/.aws` 后 `aws s3 ls` | 回到 `Unable to locate credentials` |

## 成本与清理

- 仅 1 台 Amazon Linux 2023 t3.micro 实例约 15 分钟，免费额度内 $0；公有 IPv4 与 8 GiB gp3 根卷按分钟折算均不到 $0.01；IAM 用户与访问密钥免费。
- 实验后清理顺序：实例端 `rm -rf ~/.aws` → IAM 停用并删除访问密钥 → 终止 `hol-cli-creds` 实例 → 复核密钥列表为空、实例已终止。`cleanup.sh` 可复现密钥清理与实例终止（只处理固定演示名）。
- 本目录文件不含真实账号 ID、真实密钥、Cookie、密码或外部网址。
