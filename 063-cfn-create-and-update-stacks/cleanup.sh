#!/usr/bin/env bash
# 顶云AWS爱好者 - 清理 CloudFormation 演示堆栈
# 用法：bash cleanup.sh [堆栈名称，默认 hol-cfn-demo-stack]
# 行为：幂等删除堆栈并等待完成 -> 复核堆栈不存在
# 安全保护：只处理 hol-cfn-demo- 前缀的演示堆栈，不触碰账号其他堆栈。
set -euo pipefail

STACK_NAME="${1:-hol-cfn-demo-stack}"
REGION="${AWS_DEFAULT_REGION:-ap-northeast-1}"
export AWS_DEFAULT_REGION="$REGION"

case "$STACK_NAME" in
    hol-cfn-demo-*) ;;
    *)
        echo "拒绝：cleanup.sh 只清理 hol-cfn-demo- 前缀的演示堆栈（收到：$STACK_NAME）。" >&2
        exit 1
        ;;
esac

echo "区域：$REGION"
echo "演示堆栈：$STACK_NAME"

if ! aws cloudformation describe-stacks --stack-name "$STACK_NAME" --region "$REGION" >/dev/null 2>&1; then
    echo "堆栈不存在或已删除，无需清理。"
    exit 0
fi

echo "删除堆栈并等待完成（关联 EC2 与安全组由 CloudFormation 自动清理）"
aws cloudformation delete-stack --stack-name "$STACK_NAME" --region "$REGION"
aws cloudformation wait stack-delete-complete --stack-name "$STACK_NAME" --region "$REGION"

if aws cloudformation describe-stacks --stack-name "$STACK_NAME" --region "$REGION" >/dev/null 2>&1; then
    echo "错误：堆栈仍存在，请到控制台查看事件状态原因。" >&2
    exit 1
fi
echo "已确认 $STACK_NAME 删除完成，无残留资源。"
