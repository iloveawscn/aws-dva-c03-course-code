#!/usr/bin/env bash
# 顶云AWS爱好者 - 017 配置 AWS CLI 凭证清理脚本
# 用法：bash cleanup.sh [区域]
# 行为：
#   1) 删除演示用户 hol-cli-creds-user 名下的全部访问密钥（先停用再删除），并轮询确认列表为空；
#   2) 终止演示实例 hol-cli-creds 并等待 terminated 终态。
# 安全保护：只处理固定演示用户名与实例名，不触碰其他 IAM 用户或 EC2 实例。
set -euo pipefail

REGION="${1:-${AWS_DEFAULT_REGION:-ap-northeast-1}}"
USER_NAME="hol-cli-creds-user"
INSTANCE_NAME="hol-cli-creds"
export AWS_DEFAULT_REGION="$REGION"

echo "区域：$REGION"

echo "1) 清理演示用户访问密钥：$USER_NAME"
if aws iam get-user --user-name "$USER_NAME" >/dev/null 2>&1; then
    KEY_IDS="$(aws iam list-access-keys --user-name "$USER_NAME" --query 'AccessKeyMetadata[].AccessKeyId' --output text 2>/dev/null || true)"
    if [ -z "$KEY_IDS" ] || [ "$KEY_IDS" = "None" ]; then
        echo "   访问密钥列表已为空，跳过。"
    else
        for KEY_ID in $KEY_IDS; do
            echo "   停用访问密钥：$KEY_ID"
            aws iam update-access-key --user-name "$USER_NAME" --access-key-id "$KEY_ID" --status Inactive >/dev/null
            sleep 2
            echo "   删除访问密钥：$KEY_ID"
            aws iam delete-access-key --user-name "$USER_NAME" --access-key-id "$KEY_ID" >/dev/null
        done
    fi
    LEFT="$(aws iam list-access-keys --user-name "$USER_NAME" --query 'AccessKeyMetadata[].AccessKeyId' --output text 2>/dev/null || true)"
    if [ -n "$LEFT" ] && [ "$LEFT" != "None" ]; then
        echo "警告：$USER_NAME 仍有访问密钥残留：$LEFT" >&2
        exit 1
    fi
    echo "   已确认访问密钥列表为空。"
else
    echo "   用户 $USER_NAME 不存在，跳过密钥清理。"
fi

echo "2) 终止演示实例：$INSTANCE_NAME"
INSTANCE_IDS="$(aws ec2 describe-instances \
    --filters "Name=tag:Name,Values=${INSTANCE_NAME}" "Name=instance-state-name,Values=pending,running,stopping,stopped" \
    --query 'Reservations[].Instances[].InstanceId' --output text --region "$REGION" 2>/dev/null || true)"
if [ -z "$INSTANCE_IDS" ] || [ "$INSTANCE_IDS" = "None" ]; then
    echo "   未发现运行中的 ${INSTANCE_NAME} 实例，跳过。"
else
    aws ec2 terminate-instances --instance-ids $INSTANCE_IDS --region "$REGION" >/dev/null
    aws ec2 wait instance-terminated --instance-ids $INSTANCE_IDS --region "$REGION"
    echo "   实例已终止。"
fi

echo "已确认 ${USER_NAME} 访问密钥清零、${INSTANCE_NAME} 实例终止；演示用户与其只读策略如不再需要，可在 IAM 控制台手动删除。"
