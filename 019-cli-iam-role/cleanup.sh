#!/usr/bin/env bash
# 顶云AWS爱好者 - 019 CLI 承担 IAM 角色 清理脚本
# 用法：bash cleanup.sh [区域]
# 行为：
#   1) 移除角色 hol-cli-assume-role 上附加的托管策略并删除角色；
#   2) 删除用户 hol-cli-role-user 的访问密钥、内联策略并删除用户；
#   3) 终止实例 hol-cli-role 并等待 terminated 终态。
# 安全保护：只处理固定演示角色名、用户名与实例名，不触碰其他 IAM 资源或 EC2 实例。
set -euo pipefail

REGION="${1:-${AWS_DEFAULT_REGION:-ap-northeast-1}}"
ROLE_NAME="hol-cli-assume-role"
USER_NAME="hol-cli-role-user"
INSTANCE_NAME="hol-cli-role"
export AWS_DEFAULT_REGION="$REGION"

echo "区域：$REGION"

echo "1) 清理演示角色：$ROLE_NAME"
if aws iam get-role --role-name "$ROLE_NAME" >/dev/null 2>&1; then
    POLICIES="$(aws iam list-attached-role-policies --role-name "$ROLE_NAME" --query 'AttachedPolicies[].PolicyArn' --output text 2>/dev/null || true)"
    if [ -n "$POLICIES" ] && [ "$POLICIES" != "None" ]; then
        for ARN in $POLICIES; do
            echo "   移除托管策略：$ARN"
            aws iam detach-role-policy --role-name "$ROLE_NAME" --policy-arn "$ARN" >/dev/null
        done
    fi
    aws iam delete-role --role-name "$ROLE_NAME"
    echo "   角色已删除。"
else
    echo "   角色不存在，跳过。"
fi

echo "2) 清理演示用户：$USER_NAME"
if aws iam get-user --user-name "$USER_NAME" >/dev/null 2>&1; then
    KEY_IDS="$(aws iam list-access-keys --user-name "$USER_NAME" --query 'AccessKeyMetadata[].AccessKeyId' --output text 2>/dev/null || true)"
    if [ -n "$KEY_IDS" ] && [ "$KEY_IDS" != "None" ]; then
        for KEY_ID in $KEY_IDS; do
            echo "   停用并删除访问密钥：$KEY_ID"
            aws iam update-access-key --user-name "$USER_NAME" --access-key-id "$KEY_ID" --status Inactive >/dev/null
            sleep 2
            aws iam delete-access-key --user-name "$USER_NAME" --access-key-id "$KEY_ID" >/dev/null
        done
    fi
    INLINE_POLICIES="$(aws iam list-user-policies --user-name "$USER_NAME" --query 'PolicyNames[]' --output text 2>/dev/null || true)"
    if [ -n "$INLINE_POLICIES" ] && [ "$INLINE_POLICIES" != "None" ]; then
        for POLICY_NAME in $INLINE_POLICIES; do
            echo "   删除内联策略：$POLICY_NAME"
            aws iam delete-user-policy --user-name "$USER_NAME" --policy-name "$POLICY_NAME" >/dev/null
        done
    fi
    aws iam delete-user --user-name "$USER_NAME"
    echo "   用户已删除。"
else
    echo "   用户不存在，跳过。"
fi

echo "3) 终止演示实例：$INSTANCE_NAME"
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

echo "已确认角色 ${ROLE_NAME}、用户 ${USER_NAME} 与实例 ${INSTANCE_NAME} 清理完成；无临时凭证残留（实例随终止销毁）。"
