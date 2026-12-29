# 019 CLI 承担 IAM 角色 — 演示素材、AssumeRole 资源方案与清理脚本

品牌：**顶云AWS爱好者**。本目录对应 `019` 实操课「CLI 承担 IAM 角色」：在 Amazon Linux 2023 EC2 实例上用 AWS CLI 命名 profile 承担 IAM 角色，对比默认身份与角色身份权限，验证权限跟着角色走，并安全清理全部资源。

## 文件清单

- `hol-cli-assume.config`：命名 profile 脱敏模板（`[profile hol-cli-assume]` + `<YOUR_ACCOUNT_ID>` 占位符 + `source_profile = default` + `region = ap-northeast-1`）。
- `assume-role-trust-policy.json`：角色信任策略脱敏模板（Principal 为演示用户 ARN，Action `sts:AssumeRole`）。
- `demo-user-assume-policy.json`：源用户内联策略脱敏模板（仅允许对目标角色 ARN 执行 `sts:AssumeRole`）。
- `cli-commands.sh`：实例终端命令清单（默认身份 AccessDenied → 写入 profile → 角色身份成功 → 追加 S3 权限后验证 → 多 profile 结构 → 清理）。
- `cleanup.sh`：移除角色托管策略并删除角色、删除用户访问密钥/内联策略并删除用户、终止实例；只处理固定演示名。
- `README.md`：本说明。

## 预置资源方案（录制前准备，零费用）

> 以下方案中 `<YOUR_ACCOUNT_ID>` 在录制环境替换为实际 12 位账号 ID；交付文件与画面均不写入/不展示真实账号 ID。

1. **IAM 用户 `hol-cli-role-user`**：不启用控制台访问；内联策略内容见 `demo-user-assume-policy.json`（仅 `sts:AssumeRole` 到 `hol-cli-assume-role`）；创建 1 组访问密钥，并在 `hol-cli-role` 实例上用 `aws configure` 预配置到默认 profile（沿用 017 的密钥配置流程，注意保护密钥安全）。
2. **IAM 角色 `hol-cli-assume-role`**：信任策略见 `assume-role-trust-policy.json`（Principal 为 `hol-cli-role-user`）；初始附加托管策略 `AmazonEC2ReadOnlyAccess`；录制中 s005 在控制台追加 `AmazonS3ReadOnlyAccess`。
3. **实例 `hol-cli-role`**：Amazon Linux 2023（预装 AWS CLI 第二版）、t3.micro、不附加实例角色（使用默认 profile 的访问密钥）、EC2 Instance Connect（默认用户 `ec2-user`）、默认 VPC + 公有 IP + SSH 22 端口。

## 控制台对应步骤（中文界面）

1. IAM「用户」→ `hol-cli-role-user`：查看「权限」只有允许代入角色的内联策略；IAM「角色」→ `hol-cli-assume-role`：查看「信任关系」与「权限」（`AmazonEC2ReadOnlyAccess`），复制角色 ARN。
2. EC2「启动实例」→ 名称 `hol-cli-role` → Amazon Linux 2023 → `t3.micro` →「继续操作而不使用密钥对」→ 默认 VPC、公有 IP、SSH 22；高级详细信息不选 IAM 实例配置文件 → 启动并等待「运行中 + 状态检查通过」。
3. 实例「连接」→ EC2 Instance Connect（`ec2-user`）→ `aws ec2 describe-instances`（预期 `AccessDenied`）。
4. 终端 `aws configure set role_arn ... --profile hol-cli-assume`、`aws configure set source_profile default --profile hol-cli-assume`、`aws configure set region ap-northeast-1 --profile hol-cli-assume` → `cat ~/.aws/config`。
5. `aws ec2 describe-instances --profile hol-cli-assume`（成功）；IAM 角色「权限」→「添加权限」→「附加策略」→ `AmazonS3ReadOnlyAccess` → 添加。
6. 终端 `aws s3 ls`（预期 `AccessDenied`）→ `aws s3 ls --profile hol-cli-assume`（成功，空列表或桶列表）；`aws configure list-profiles`。
7. 清理：`rm -rf ~/.aws` → IAM 角色移除两条托管策略并删除角色 → 用户删除访问密钥、移除内联策略并删除用户 → EC2 终止 `hol-cli-role`。

## 预期结果

| 阶段 | 命令 | 预期 |
| :--- | :--- | :--- |
| 默认身份 | `aws ec2 describe-instances` | `AccessDenied` |
| 写 profile | `aws configure set ...` ×3 + `cat ~/.aws/config` | 出现 `[profile hol-cli-assume]`，含 `role_arn`、`source_profile = default`、`region = ap-northeast-1` |
| 角色身份 | `aws ec2 describe-instances --profile hol-cli-assume --query ... --output table` | 表格出现实例（无 AccessDenied） |
| 角色追加 S3 只读后 | `aws s3 ls` / `aws s3 ls --profile hol-cli-assume` | 前者 `AccessDenied`；后者成功（空列表或桶列表） |
| 多 profile | `aws configure list-profiles` | 列出 `default` 与 `hol-cli-assume` |
| 清理 | `rm -rf ~/.aws` 后 `aws s3 ls` | `Unable to locate credentials` |

## 临时凭证安全口径（硬红线）

- 本讲**不运行** `aws sts assume-role` 打印临时凭证，**不读取** `~/.aws/cli/cache` 下的缓存文件，**不运行** `aws configure get` 查看密钥；验证只通过 `describe-instances` / `s3 ls` 的命令结果完成。
- 临时凭证包含临时访问密钥、秘密访问密钥与会话令牌，由 CLI 自动缓存并刷新；不打印、不复制、不写入文稿与字幕。
- 角色 ARN 含 12 位账号 ID：示例模板中统一使用 `<YOUR_ACCOUNT_ID>` 占位符，使用时请替换为自己的演示账号 ID。

## 成本与清理

- 仅 1 台 Amazon Linux 2023 t3.micro 实例约 20 分钟，免费额度内 $0；公有 IPv4 与 8 GiB gp3 根卷按分钟折算均不到 $0.01；IAM 用户、角色、访问密钥全部免费。
- 实验后清理：实例端 `rm -rf ~/.aws` → 角色移除两条托管策略并删除 → 用户删除访问密钥、移除内联策略并删除 → 终止 `hol-cli-role` 实例并等待已终止。`cleanup.sh` 可复现（只处理固定演示名）。
- 本目录文件不含真实账号 ID、访问密钥、临时凭证、Cookie、密码或外部网址。
