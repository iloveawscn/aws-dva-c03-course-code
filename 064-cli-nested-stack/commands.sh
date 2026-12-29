#!/usr/bin/env bash
# 064 full AWS CLI workflow: create a CloudFormation nested stack (VPC + two subnets) from S3-hosted child templates.
# All commands use --region ap-northeast-1 and --no-cli-pager; create-stack output is stripped of the ARN prefix.
set -euo pipefail

REGION="ap-northeast-1"
export AWS_DEFAULT_REGION="$REGION"
STACK_NAME="hol-b11-nested-stack"
BUCKET="hol-b11-nested-$(date +%s)"
BASE="https://${BUCKET}.s3.${REGION}.amazonaws.com"

# ---------- 1) Create the three child templates (this script ships them in the same directory) ----------
ls -l vpc.yaml subnet-one.yaml subnet-two.yaml main.yaml

# ---------- 2) Create the template bucket and upload child templates ----------
aws s3 mb "s3://${BUCKET}" --region "$REGION" --no-cli-pager
aws s3 cp vpc.yaml "s3://${BUCKET}/" --region "$REGION" --no-cli-pager
aws s3 cp subnet-one.yaml "s3://${BUCKET}/" --region "$REGION" --no-cli-pager
aws s3 cp subnet-two.yaml "s3://${BUCKET}/" --region "$REGION" --no-cli-pager
aws s3 ls "s3://${BUCKET}/" --region "$REGION" --no-cli-pager

# ---------- 3) Render main.yaml with the actual HTTPS template URLs ----------
sed "s#<TEMPLATE_BASE_URL>#${BASE}#g" main.yaml > main.ready.yaml
grep -n "TemplateURL" main.ready.yaml

# ---------- 4) Create the parent stack and wait ----------
aws cloudformation create-stack --stack-name "$STACK_NAME" --template-body file://main.ready.yaml \
  --capabilities CAPABILITY_NAMED_IAM --region "$REGION" --no-cli-pager \
  --query 'StackId' --output text | sed -E 's#^arn:aws:cloudformation:[^:]+:[0-9]+:stack/##'
aws cloudformation wait stack-create-complete --stack-name "$STACK_NAME" --region "$REGION"
aws cloudformation describe-stacks --stack-name "$STACK_NAME" \
  --query 'Stacks[0].StackStatus' --output text --region "$REGION" --no-cli-pager

# ---------- 5) List nested stacks and outputs (no account IDs printed) ----------
aws cloudformation list-stacks --query "StackSummaries[?contains(StackName, '${STACK_NAME}')].[StackName,StackStatus]" \
  --output text --region "$REGION" --no-cli-pager
aws cloudformation describe-stacks --stack-name "$STACK_NAME" \
  --query 'Stacks[0].Outputs[].OutputKey' --output text --region "$REGION" --no-cli-pager

# ---------- 6) Cleanup: delete parent stack (nested stacks are deleted in reverse dependency order) ----------
aws cloudformation delete-stack --stack-name "$STACK_NAME" --region "$REGION" --no-cli-pager
aws cloudformation wait stack-delete-complete --stack-name "$STACK_NAME" --region "$REGION"
aws cloudformation list-stacks --query "StackSummaries[?StackName=='${STACK_NAME}'].[StackName,StackStatus]" \
  --output text --region "$REGION" --no-cli-pager

# ---------- 7) Cleanup: the S3 template bucket is NOT part of the stack ----------
aws s3 rm "s3://${BUCKET}" --recursive --region "$REGION" --no-cli-pager
aws s3 rb "s3://${BUCKET}" --region "$REGION" --no-cli-pager

# ---------- 8) Read-only verification (expected: empty output) ----------
aws s3api list-buckets --query "Buckets[?Name=='${BUCKET}'].Name" --output text --region "$REGION" --no-cli-pager
aws ec2 describe-vpcs --filters Name=tag:Name,Values=hol-b11-nested-vpc --query 'Vpcs[].VpcId' \
  --output text --region "$REGION" --no-cli-pager
aws ec2 describe-subnets --filters Name=tag:Name,Values=hol-b11-nested-subnet-one,hol-b11-nested-subnet-two \
  --query 'Subnets[].SubnetId' --output text --region "$REGION" --no-cli-pager
aws ec2 describe-vpcs --filters Name=isDefault,Values=true --query 'Vpcs[].VpcId' \
  --output text --region "$REGION" --no-cli-pager
echo "verify-done"
