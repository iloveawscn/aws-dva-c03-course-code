#!/usr/bin/env bash
# 顶云AWS爱好者 - 026 创建并挂载 EBS 卷 清理脚本
# 用法：bash cleanup.sh [区域]
# 行为（严格按终态顺序）：
#   1) 终止实例 hol-ebs-a / hol-ebs-b 并等待 terminated；
#   2) 轮询等待两块根卷随实例删除（按 attachment.instance-id 过滤，不触碰其他卷）；
#   3) 轮询等待数据卷 hol-ebs-data-a / hol-ebs-data-b 变为 available 后删除；
#   4) 删除快照 hol-ebs-snap；
#   5) 删除安全组 hol-ebs-demo-sg。
# 安全保护：只处理固定演示名与固定标签，不触碰账号中其他实例、卷、快照或安全组。
set -euo pipefail

REGION="${1:-${AWS_DEFAULT_REGION:-ap-northeast-1}}"
INSTANCE_NAMES=("hol-ebs-a" "hol-ebs-b")
DATA_VOL_NAMES=("hol-ebs-data-a" "hol-ebs-data-b")
SNAPSHOT_NAME="hol-ebs-snap"
SG_NAME="hol-ebs-demo-sg"
export AWS_DEFAULT_REGION="$REGION"

echo "区域：$REGION"

echo "1) 终止演示实例：${INSTANCE_NAMES[*]}"
INSTANCE_IDS=""
for NAME in "${INSTANCE_NAMES[@]}"; do
    IDS="$(aws ec2 describe-instances \
        --filters "Name=tag:Name,Values=${NAME}" "Name=instance-state-name,Values=pending,running,stopping,stopped" \
        --query 'Reservations[].Instances[].InstanceId' --output text --region "$REGION" 2>/dev/null || true)"
    if [ -n "$IDS" ] && [ "$IDS" != "None" ]; then
        INSTANCE_IDS="$INSTANCE_IDS $IDS"
    fi
done
if [ -z "${INSTANCE_IDS// /}" ]; then
    echo "   未发现运行中的演示实例，跳过终止。"
else
    echo "   终止实例：$INSTANCE_IDS"
    aws ec2 terminate-instances --instance-ids $INSTANCE_IDS --region "$REGION" >/dev/null
    aws ec2 wait instance-terminated --instance-ids $INSTANCE_IDS --region "$REGION"
    echo "   实例已终止。"

    echo "2) 等待根卷随实例删除（按 attachment.instance-id 轮询）"
    for _ in $(seq 1 60); do
        LEFT_ROOT="$(aws ec2 describe-volumes \
            --filters "Name=attachment.instance-id,Values=$(echo $INSTANCE_IDS | tr ' ' ',')" \
            --query 'Volumes[].VolumeId' --output text --region "$REGION" 2>/dev/null || true)"
        if [ -z "$LEFT_ROOT" ] || [ "$LEFT_ROOT" = "None" ]; then
            echo "   根卷已随实例删除。"
            break
        fi
        sleep 5
    done
fi

echo "3) 删除数据卷：${DATA_VOL_NAMES[*]}（等待 available 后删除）"
for NAME in "${DATA_VOL_NAMES[@]}"; do
    VOL_ID="$(aws ec2 describe-volumes \
        --filters "Name=tag:Name,Values=${NAME}" \
        --query 'Volumes[].VolumeId' --output text --region "$REGION" 2>/dev/null || true)"
    if [ -z "$VOL_ID" ] || [ "$VOL_ID" = "None" ]; then
        echo "   ${NAME} 不存在，跳过。"
        continue
    fi
    for _ in $(seq 1 60); do
        STATE="$(aws ec2 describe-volumes --volume-ids $VOL_ID --query 'Volumes[0].State' --output text --region "$REGION")"
        if [ "$STATE" = "available" ]; then
            break
        fi
        echo "   ${NAME} 当前状态：$STATE，等待 available..."
        sleep 5
    done
    echo "   删除数据卷：${NAME} ($VOL_ID)"
    aws ec2 delete-volume --volume-id $VOL_ID --region "$REGION"
done

echo "4) 删除快照：$SNAPSHOT_NAME"
SNAPSHOT_IDS="$(aws ec2 describe-snapshots --owner-ids self \
    --filters "Name=tag:Name,Values=${SNAPSHOT_NAME}" \
    --query 'Snapshots[].SnapshotId' --output text --region "$REGION" 2>/dev/null || true)"
if [ -n "$SNAPSHOT_IDS" ] && [ "$SNAPSHOT_IDS" != "None" ]; then
    for SNAP_ID in $SNAPSHOT_IDS; do
        aws ec2 delete-snapshot --snapshot-id "$SNAP_ID" --region "$REGION"
    done
    echo "   快照已删除。"
else
    echo "   快照不存在，跳过。"
fi

echo "5) 删除安全组：$SG_NAME"
SG_IDS="$(aws ec2 describe-security-groups \
    --filters "Name=group-name,Values=${SG_NAME}" \
    --query 'SecurityGroups[].GroupId' --output text --region "$REGION" 2>/dev/null || true)"
if [ -n "$SG_IDS" ] && [ "$SG_IDS" != "None" ]; then
    for SG_ID in $SG_IDS; do
        aws ec2 delete-security-group --group-id "$SG_ID" --region "$REGION"
    done
    echo "   安全组已删除。"
else
    echo "   安全组不存在，跳过。"
fi

echo "已确认实例、根卷、数据卷、快照与安全组清理完成。"
