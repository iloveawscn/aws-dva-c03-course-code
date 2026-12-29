#!/usr/bin/env bash
# 顶云AWS爱好者 - Secrets Manager CLI 演示命令
# 用法：bash secrets-cli-commands.sh
# 前置：已在控制台创建演示密钥 hol/demo/app-db（纯演示假数据），或在 CloudShell 中执行
# 说明：按课程演示顺序依次执行 list-secrets / describe-secret / get-secret-value /
#       update-secret / 复读 / delete-secret（默认恢复窗口）/ force-delete-without-recovery。
set -euo pipefail

REGION="${AWS_DEFAULT_REGION:-ap-northeast-1}"
SECRET_ID="hol/demo/app-db"
export AWS_DEFAULT_REGION="$REGION"

echo "区域：$REGION"
echo "演示密钥：$SECRET_ID"

echo "== 1) list-secrets：列出密钥摘要（不含密钥值）=="
aws secretsmanager list-secrets --region "$REGION" --query 'SecretList[].Name' --output text

echo "== 2) describe-secret：查看元数据（不含密钥值）=="
aws secretsmanager describe-secret --secret-id "$SECRET_ID" --region "$REGION"

echo "== 3) get-secret-value：读取密钥值明文 =="
aws secretsmanager get-secret-value --secret-id "$SECRET_ID" --region "$REGION" --query 'SecretString' --output text

echo "== 4) update-secret：更新为新的演示假值 =="
aws secretsmanager update-secret \
  --secret-id "$SECRET_ID" \
  --secret-string '{"db_user":"demo_app","db_pass":"DemoOnly-Rotated-NotReal-2026"}' \
  --region "$REGION"

echo "== 5) 再次 get-secret-value：确认返回新值 =="
aws secretsmanager get-secret-value --secret-id "$SECRET_ID" --region "$REGION" --query 'SecretString' --output text

echo "== 6) delete-secret：默认进入恢复窗口（7–30 天，默认 30 天）=="
aws secretsmanager delete-secret --secret-id "$SECRET_ID" --region "$REGION"

echo "== 7) delete-secret --force-delete-without-recovery：立即永久删除 =="
aws secretsmanager delete-secret \
  --secret-id "$SECRET_ID" \
  --force-delete-without-recovery \
  --region "$REGION"

echo "== 8) 复核：list-secrets 不再出现演示密钥 =="
aws secretsmanager list-secrets --region "$REGION" --query 'SecretList[].Name' --output text

# 可选：若尚未在控制台创建演示密钥，可先用 sample-secret.json 创建（之后控制台「检索密钥值」同样可用）：
# aws secretsmanager create-secret --cli-input-json file://sample-secret.json --region "$REGION"
