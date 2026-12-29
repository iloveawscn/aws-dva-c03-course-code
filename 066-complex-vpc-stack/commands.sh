#!/usr/bin/env bash
# 066 AWS CLI equivalent workflow for the complex VPC stack (console path is the on-camera demo).
# All commands use --region ap-northeast-1 and --no-cli-pager. No NAT Gateway, no EIP, no instances.
set -euo pipefail

REGION="ap-northeast-1"
export AWS_DEFAULT_REGION="$REGION"
STACK_NAME="hol-b11-vpc-stack"
ENV_NAME="hol-b11-vpc"

# ---------- 1) Validate the template locally through CloudFormation ----------
aws cloudformation validate-template --template-body file://complex-vpc.yaml \
  --region "$REGION" --no-cli-pager \
  --query 'Parameters[].ParameterKey' --output text

# ---------- 2) Create the stack (no NAT Gateway in template) ----------
aws cloudformation create-stack --stack-name "$STACK_NAME" --template-body file://complex-vpc.yaml \
  --parameters ParameterKey=EnvironmentName,ParameterValue="$ENV_NAME" \
  --region "$REGION" --no-cli-pager \
  --query 'StackId' --output text | sed -E 's#^arn:aws:cloudformation:[^:]+:[0-9]+:stack/##'
aws cloudformation wait stack-create-complete --stack-name "$STACK_NAME" --region "$REGION"
aws cloudformation describe-stacks --stack-name "$STACK_NAME" \
  --query 'Stacks[0].StackStatus' --output text --region "$REGION" --no-cli-pager

# ---------- 3) Read outputs and verify no NAT Gateway exists for this VPC ----------
VPC_ID=$(aws cloudformation describe-stacks --stack-name "$STACK_NAME" \
  --query "Stacks[0].Outputs[?OutputKey=='VpcId'].OutputValue" --output text --region "$REGION" --no-cli-pager)
echo "$VPC_ID"
aws ec2 describe-subnets --filters Name=vpc-id,Values="$VPC_ID" \
  --query 'Subnets[].[AvailabilityZone,CidrBlock,MapPublicIpOnLaunch]' --output text --region "$REGION" --no-cli-pager
aws ec2 describe-nat-gateways --filter Name=vpc-id,Values="$VPC_ID" \
  --query 'NatGateways[].NatGatewayId' --output text --region "$REGION" --no-cli-pager
aws ec2 describe-route-tables --filters Name=vpc-id,Values="$VPC_ID" \
  --query 'RouteTables[].[Tags[?Key==`Name`].Value|[0],Routes[].DestinationCidrBlock]' --output text --region "$REGION" --no-cli-pager

# ---------- 4) Cleanup: delete the stack and wait for reverse-dependency deletion ----------
aws cloudformation delete-stack --stack-name "$STACK_NAME" --region "$REGION" --no-cli-pager
aws cloudformation wait stack-delete-complete --stack-name "$STACK_NAME" --region "$REGION"

# ---------- 5) Read-only verification (expected: empty for lab VPC; default VPC still present) ----------
aws ec2 describe-vpcs --filters Name=tag:Name,Values="$ENV_NAME" --query 'Vpcs[].VpcId' \
  --output text --region "$REGION" --no-cli-pager
aws ec2 describe-vpcs --filters Name=isDefault,Values=true --query 'Vpcs[].VpcId' \
  --output text --region "$REGION" --no-cli-pager
aws ec2 describe-nat-gateways --query 'NatGateways[?State!=`deleted`].NatGatewayId' \
  --output text --region "$REGION" --no-cli-pager
echo "verify-done"
