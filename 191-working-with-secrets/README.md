# 密钥管理（CLI 命令脚本、演示密钥与清理脚本）

品牌：**顶云AWS爱好者**。本目录对应 `191` 实操课「密钥管理」：在 2026 中文 Secrets Manager 控制台存储演示密钥 `hol/demo/app-db`（纯演示假数据），查看自动轮换配置与「检索密钥值」，再用 CloudShell 的 AWS CLI 完成查询、更新与删除，最后彻底清零。

## 文件清单

- `secrets-cli-commands.sh`：与课程演示一致的 CLI 命令序列——`list-secrets`、`describe-secret`、`get-secret-value`、`update-secret`、复读、`delete-secret`（默认恢复窗口）、`delete-secret --force-delete-without-recovery`、`list-secrets` 复核。
- `sample-secret.json`：`aws secretsmanager create-secret --cli-input-json file://sample-secret.json` 可用的演示密钥定义（`hol/demo/app-db`，纯演示假值）。
- `cleanup.sh`：幂等强制删除 `hol/demo/app-db`（只处理 `hol/demo/` 前缀，跳过恢复窗口立即永久删除并复核）。
- `README.md`：本说明。

## 使用方式

在 Secrets Manager 中文控制台存储密钥，再在 CloudShell 按 `secrets-cli-commands.sh` 逐条执行。实验后清理：

```bash
bash cleanup.sh
```

可选：若不在控制台创建，也可以直接用演示密钥 JSON 创建：

```bash
aws secretsmanager create-secret --cli-input-json file://sample-secret.json --region ap-northeast-1
```

## 演示数据（纯假值）

| 键 | 初始值 | 更新后的值 |
| :--- | :--- | :--- |
| `db_user` | `demo_app` | `demo_app` |
| `db_pass` | `DemoOnly-NotReal-2026` | `DemoOnly-Rotated-NotReal-2026` |

> 以上均为演示假数据，不是任何真实密码；严禁替换为真实凭据。密钥名称 `hol/demo/app-db`，描述「HOL 演示用应用数据库凭证」，加密密钥保持默认 AWS 托管密钥 `aws/secretsmanager`，自动轮换保持禁用。

## 预期结果

| 步骤 | 命令 | 预期 |
| :--- | :--- | :--- |
| 1 | `aws secretsmanager list-secrets` | 列表包含 `hol/demo/app-db`，不返回密钥值 |
| 2 | `aws secretsmanager describe-secret --secret-id hol/demo/app-db` | 返回名称、ARN、描述等元数据，不含密钥值 |
| 3 | `aws secretsmanager get-secret-value --secret-id hol/demo/app-db` | `SecretString` 返回初始键值对 JSON 明文 |
| 4 | `aws secretsmanager update-secret ... --secret-string ...` | 更新成功 |
| 5 | 再次 `get-secret-value` | 返回更新后的演示值 |
| 6 | `aws secretsmanager delete-secret --secret-id hol/demo/app-db` | 进入恢复窗口（默认 7–30 天，默认 30 天），等待期内可恢复 |
| 7 | `aws secretsmanager delete-secret ... --force-delete-without-recovery` | 跳过恢复窗口立即永久删除 |
| 8 | `aws secretsmanager list-secrets` | 列表不再出现 `hol/demo/app-db` |

## 考点与成本

- 默认加密密钥为 AWS 托管密钥 `aws/secretsmanager`；也可选客户托管 KMS 密钥，但需在 KMS 密钥策略中允许 Secrets Manager 使用。
- 「其他类型的密钥」启用自动轮换需要指定 Lambda 轮换函数（RDS 等受支持数据库可开箱即用）；自定义密钥轮换逻辑要自己实现，可由 Lambda 调用 `update-secret` / `put-secret-value`。
- `describe-secret` 只返回元数据，不含密钥值；`get-secret-value` 返回 `SecretString` 明文，权限敏感，按最小权限授权并用 CloudTrail 审计。
- `delete-secret` 默认进入 7–30 天恢复窗口（默认 30 天），等待期内不可正常读取但可恢复；`--force-delete-without-recovery` 立即永久删除、不可恢复。
- 本实验只创建 1 个演示密钥（$0.40/月按日折算 + 少量 API 请求），预估约 **$0.01**；不创建 RDS / Lambda / 客户托管 KMS 密钥；实验结束后请立即彻底删除。
- 账号 ID、ARN 涉及敏感信息请勿外泄，本仓库文件不含真实账号信息。
