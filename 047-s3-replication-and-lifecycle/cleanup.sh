#!/usr/bin/env bash
# 顶云AWS爱好者 - 清理 S3 跨区域复制与生命周期演示资源
# 用法：bash cleanup.sh --src <源桶> --dst <目标桶> [--role <自动创建的复制角色名>]
#       [--region-src ap-northeast-1] [--region-dst ap-southeast-1]
# 行为：清空两桶所有对象版本与删除标记 -> 删除两桶 -> 删除复制 IAM 角色（若提供）
# 安全保护：只处理 hol-rep-src- / hol-rep-dst- 前缀桶，避免误删账号既有存储桶。
set -euo pipefail

SRC_BUCKET=""
DST_BUCKET=""
ROLE_NAME=""
REGION_SRC="${AWS_DEFAULT_REGION:-ap-northeast-1}"
REGION_DST="ap-southeast-1"

while [ $# -gt 0 ]; do
    case "$1" in
        --src)
            SRC_BUCKET="${2:-}"
            shift 2
            ;;
        --dst)
            DST_BUCKET="${2:-}"
            shift 2
            ;;
        --role)
            ROLE_NAME="${2:-}"
            shift 2
            ;;
        --region-src)
            REGION_SRC="${2:-}"
            shift 2
            ;;
        --region-dst)
            REGION_DST="${2:-}"
            shift 2
            ;;
        *)
            echo "未知参数：$1" >&2
            echo "用法：bash cleanup.sh --src <源桶> --dst <目标桶> [--role <复制角色名>] [--region-src ap-northeast-1] [--region-dst ap-southeast-1]" >&2
            exit 1
            ;;
    esac
done

if [ -z "$SRC_BUCKET" ] || [ -z "$DST_BUCKET" ]; then
    echo "用法：bash cleanup.sh --src <源桶> --dst <目标桶> [--role <复制角色名>]" >&2
    exit 1
fi

case "$SRC_BUCKET" in
    hol-rep-src-*) ;;
    *)
        echo "拒绝：源桶必须是 hol-rep-src- 前缀（收到：$SRC_BUCKET）。" >&2
        exit 1
        ;;
esac

case "$DST_BUCKET" in
    hol-rep-dst-*) ;;
    *)
        echo "拒绝：目标桶必须是 hol-rep-dst- 前缀（收到：$DST_BUCKET）。" >&2
        exit 1
        ;;
esac

empty_and_delete_bucket() {
    local bucket="$1"
    local region="$2"
    echo "清空桶内所有对象版本与删除标记：$bucket（$region）"
    while true; do
        local out count payload
        out="$(aws s3api list-object-versions --bucket "$bucket" --region "$region" --max-keys 1000 --output json 2>/dev/null || true)"
        if [ -z "$out" ]; then
            break
        fi
        count="$(printf '%s' "$out" | python3 -c 'import json,sys; d=json.load(sys.stdin); print(len(d.get("Versions",[]))+len(d.get("DeleteMarkers",[])))')"
        if [ "$count" -eq 0 ]; then
            break
        fi
        payload="$(printf '%s' "$out" | python3 -c 'import json,sys; d=json.load(sys.stdin); items=[{"Key":v["Key"],"VersionId":v["VersionId"]} for v in d.get("Versions",[])+d.get("DeleteMarkers",[])]; print(json.dumps({"Objects":items,"Quiet":True}))')"
        aws s3api delete-objects --bucket "$bucket" --region "$region" --delete "$payload" >/dev/null
    done
    echo "删除存储桶：$bucket"
    aws s3api delete-bucket --bucket "$bucket" --region "$region"
}

echo "区域：源桶 $REGION_SRC，目标桶 $REGION_DST"
empty_and_delete_bucket "$SRC_BUCKET" "$REGION_SRC"
empty_and_delete_bucket "$DST_BUCKET" "$REGION_DST"

if [ -n "$ROLE_NAME" ]; then
    echo "删除自动创建的复制 IAM 角色：$ROLE_NAME"
    for policy_arn in $(aws iam list-attached-role-policies --role-name "$ROLE_NAME" --query 'AttachedPolicies[].PolicyArn' --output text 2>/dev/null || true); do
        aws iam detach-role-policy --role-name "$ROLE_NAME" --policy-arn "$policy_arn"
    done
    for policy_name in $(aws iam list-role-policies --role-name "$ROLE_NAME" --query 'PolicyNames[]' --output text 2>/dev/null || true); do
        aws iam delete-role-policy --role-name "$ROLE_NAME" --policy-name "$policy_name"
    done
    aws iam delete-role --role-name "$ROLE_NAME"
    echo "复制角色已删除。"
else
    echo "未提供 --role，跳过 IAM 角色删除（请到 IAM 控制台手动删除自动创建的复制角色）。"
fi

echo "已确认演示桶清理完成；请确认存储桶列表无 hol-rep- 前缀桶。"
