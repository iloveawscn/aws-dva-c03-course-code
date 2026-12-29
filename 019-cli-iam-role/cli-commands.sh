#!/usr/bin/env bash
# 顶云AWS爱好者 - 019 CLI 承担 IAM 角色 演示命令清单（Amazon Linux 2023 / EC2 Instance Connect）
# 前提：
#   - 实例默认 profile 已配置 hol-cli-role-user 的访问密钥（实验前预先配置，切勿暴露密钥）
#   - 角色 hol-cli-assume-role 已预置：信任 hol-cli-role-user，初始附加 AmazonEC2ReadOnlyAccess
#   - 用户只有一条内联策略：允许对 hol-cli-assume-role 执行 sts:AssumeRole
# 说明：本文件用 <YOUR_ACCOUNT_ID> 占位符，不含任何真实账号 ID、访问密钥或临时凭证。

set -euo pipefail

export AWS_DEFAULT_REGION="${AWS_DEFAULT_REGION:-ap-northeast-1}"
ROLE_ARN="arn:aws:iam::<YOUR_ACCOUNT_ID>:role/hol-cli-assume-role"
PROFILE="hol-cli-assume"

echo "== 1. 默认身份：应无 EC2 权限（预期 AccessDenied） =="
aws ec2 describe-instances \
  --query 'Reservations[].Instances[].{InstanceId:InstanceId,Type:InstanceType,State:State.Name,AZ:Placement.AvailabilityZone}' \
  --output table || true

echo "== 2. 写入角色 profile（不新增访问密钥） =="
# 实验时把 <YOUR_ACCOUNT_ID> 替换为实际账号 ID；注意保护真实 ARN 与账号 ID。
aws configure set role_arn "$ROLE_ARN" --profile "$PROFILE"
aws configure set source_profile default --profile "$PROFILE"
aws configure set region ap-northeast-1 --profile "$PROFILE"

echo "== 3. 查看 config 结构（含 [profile hol-cli-assume] 段） =="
cat ~/.aws/config

echo "== 4. 以角色 profile 查询（预期成功，表格中出现实例） =="
aws ec2 describe-instances --profile "$PROFILE" \
  --query 'Reservations[].Instances[].{InstanceId:InstanceId,Type:InstanceType,State:State.Name,AZ:Placement.AvailabilityZone}' \
  --output table

echo "== 5. 在 IAM 控制台给角色追加 AmazonS3ReadOnlyAccess 后验证 =="
echo "默认身份（预期 AccessDenied）："
aws s3 ls || true
echo "角色 profile（预期成功，空列表或桶列表）："
aws s3 ls --profile "$PROFILE"

echo "== 6. 多 profile 结构 =="
aws configure list-profiles
cat ~/.aws/config

echo "== 7. 清理实例端配置 =="
echo "rm -rf ~/.aws"
echo "aws s3 ls   # 预期回到 Unable to locate credentials"

echo "完成：不打印任何临时凭证；CLI 缓存位于 ~/.aws/cli/cache，随实例清理。"
