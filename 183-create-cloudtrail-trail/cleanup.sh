#!/usr/bin/env bash
# 顶云AWS爱好者 - 清理 CloudTrail 演示跟踪与自动创建的 S3 日志桶
# 用法：bash cleanup.sh [--trail demo-management-trail] [--bucket <aws-cloudtrail-logs-...>] [--region ap-northeast-1]
# 行为：删除演示跟踪 -> 清空并删除 aws-cloudtrail-logs- 前缀日志桶（若提供）-> 只读复核
# 安全保护：只清理 aws-cloudtrail-logs- 前缀桶，避免误删账号既有存储桶。
set -euo pipefail

TRAIL_NAME="demo-management-trail"
BUCKET=""
REGION="${AWS_DEFAULT_REGION:-ap-northeast-1}"

while [ $# -gt 0 ]; do
    case "$1" in
        --trail)
            TRAIL_NAME="${2:-}"
            shift 2
            ;;
        --bucket)
            BUCKET="${2:-}"
            shift 2
            ;;
        --region)
            REGION="${2:-}"
            shift 2
            ;;
        *)
            echo "未知参数：$1" >&2
            echo "用法：bash cleanup.sh [--trail demo-management-trail] [--bucket <aws-cloudtrail-logs-...>] [--region ap-northeast-1]" >&2
            exit 1
            ;;
    esac
done

export AWS_DEFAULT_REGION="$REGION"
echo "区域：$REGION"

if [ -n "$BUCKET" ]; then
    case "$BUCKET" in
        aws-cloudtrail-logs-*) ;;
        *)
            echo "拒绝：cleanup.sh 只清理 aws-cloudtrail-logs- 前缀的日志桶（收到：$BUCKET）。" >&2
            exit 1
            ;;
    esac
fi

echo "1) 删除跟踪：$TRAIL_NAME"
if aws cloudtrail delete-trail --name "$TRAIL_NAME" --region "$REGION" 2>/dev/null; then
    echo "   跟踪已删除。"
else
    echo "   跟踪不存在或已删除，跳过。"
fi

if [ -n "$BUCKET" ]; then
    echo "2) 清空日志桶：$BUCKET"
    aws s3 rm "s3://$BUCKET" --recursive --region "$REGION" || true
    echo "3) 删除日志桶：$BUCKET"
    aws s3 rb "s3://$BUCKET" --region "$REGION"
else
    echo "2) 未提供 --bucket，跳过 S3 日志桶清空与删除（请到控制台手动清空并删除 aws-cloudtrail-logs- 演示桶）。"
fi

echo "4) 复核跟踪列表："
REMAIN="$(aws cloudtrail describe-trails --region "$REGION" --query "trailList[?Name=='$TRAIL_NAME'].Name" --output text)"
if [ -n "$REMAIN" ]; then
    echo "错误：跟踪 $TRAIL_NAME 仍存在，请到控制台确认。" >&2
    exit 1
fi
echo "已确认 $TRAIL_NAME 清理完成，无残留计费项。"
