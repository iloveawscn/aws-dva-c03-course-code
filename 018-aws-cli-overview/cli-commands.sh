#!/usr/bin/env bash
# 顶云AWS爱好者 - 018 AWS CLI 使用概览 演示命令清单（Amazon Linux 2023 / EC2 Instance Connect）
# 前提：实例附加了 hol-cli-overview-role（只读 EC2 查询 + 限定 hol-demo-cli-s3-* 前缀的 S3 操作），未配置访问密钥。
# 说明：本文件是命令清单，不包含任何凭证或账号信息。

set -euo pipefail

export AWS_DEFAULT_REGION="${AWS_DEFAULT_REGION:-ap-northeast-1}"
BUCKET="hol-demo-cli-s3-$(date +%Y%m%d)"

echo "== 1. 帮助体系 =="
AWS_PAGER="" aws --help | head -20
AWS_PAGER="" aws ec2 help | grep -n "describe-instances"
AWS_PAGER="" aws s3 help | head -20

echo "== 2. EC2 查询（默认 JSON；用 query + output table 精简输出，避免账号 ID 入画） =="
aws ec2 describe-instances \
  --query 'Reservations[].Instances[].{Name:Tags[?Key==`Name`]|[0].Value,InstanceId:InstanceId,Type:InstanceType,State:State.Name,AZ:Placement.AvailabilityZone}' \
  --output table

echo "== 3. S3 完整链路 =="
aws s3 mb "s3://${BUCKET}" --region "$AWS_DEFAULT_REGION"
aws s3 ls
printf 'hello from the aws cli\n' > sample-upload.txt
aws s3 cp sample-upload.txt "s3://${BUCKET}/" --region "$AWS_DEFAULT_REGION"
aws s3 ls "s3://${BUCKET}/"

echo "== 4. 删除桶：先失败（桶非空），再 --force 成功 =="
aws s3 rb "s3://${BUCKET}/" || true
aws s3 rb "s3://${BUCKET}/" --force
aws s3 ls | grep "$BUCKET" && echo "STILL_THERE" || echo "BUCKET_GONE"

echo "== 5. 帮助解决命令命名：terminate-instances =="
AWS_PAGER="" aws ec2 terminate-instances help | head -30

echo "完成：S3 桶 ${BUCKET} 已删除；实例 hol-cli-overview 在控制台终止。"
