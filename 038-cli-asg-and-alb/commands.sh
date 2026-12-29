#!/usr/bin/env bash
# 038 full AWS CLI workflow: create and clean up ALB + ASG in ap-northeast-1.
# All commands include --region ap-northeast-1 --no-cli-pager and --query minimal output.
set -euo pipefail

REGION="ap-northeast-1"
export AWS_DEFAULT_REGION="$REGION"

# ---------- 1) Variables: default VPC, two AZ subnets, latest AL2023 AMI ----------
VPC_ID=$(aws ec2 describe-vpcs --filters Name=isDefault,Values=true \
  --query 'Vpcs[0].VpcId' --output text --region "$REGION" --no-cli-pager)
SUBNETS=$(aws ec2 describe-subnets --filters Name=vpc-id,Values="$VPC_ID" Name=default-for-az,Values=true \
  --query 'Subnets[].[AvailabilityZone,SubnetId]' --output text --region "$REGION" --no-cli-pager | sort | awk 'NR<=2{print $2}')
SUBNET_A=$(echo "$SUBNETS" | sed -n 1p)
SUBNET_B=$(echo "$SUBNETS" | sed -n 2p)
AMI_ID=$(aws ssm get-parameter --name /aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64 \
  --query 'Parameter.Value' --output text --region "$REGION" --no-cli-pager)
echo "$VPC_ID $SUBNET_A $SUBNET_B $AMI_ID"

# ---------- 2) Least-privilege security groups ----------
SG_ALB=$(aws ec2 create-security-group --group-name hol-asg-cli-alb-sg \
  --description "ALB security group for CLI lab" --vpc-id "$VPC_ID" \
  --query GroupId --output text --region "$REGION" --no-cli-pager)
aws ec2 authorize-security-group-ingress --group-id "$SG_ALB" --protocol tcp --port 80 \
  --cidr 0.0.0.0/0 --region "$REGION" --no-cli-pager
SG_WEB=$(aws ec2 create-security-group --group-name hol-asg-cli-web-sg \
  --description "Web instance security group for CLI lab" --vpc-id "$VPC_ID" \
  --query GroupId --output text --region "$REGION" --no-cli-pager)
aws ec2 authorize-security-group-ingress --group-id "$SG_WEB" --protocol tcp --port 80 \
  --source-group "$SG_ALB" --region "$REGION" --no-cli-pager

# ---------- 3) Launch template with user-data and IMDSv2 required ----------
# Upload user-data.sh to CloudShell home first (Actions -> Upload file).
USER_DATA=$(base64 -w0 "$HOME/user-data.sh")
LT_DATA=$(printf '{"ImageId":"%s","InstanceType":"t3.micro","SecurityGroupIds":["%s"],"UserData":"%s","MetadataOptions":{"HttpTokens":"required","HttpPutResponseHopLimit":1,"HttpEndpoint":"enabled"}}' \
  "$AMI_ID" "$SG_WEB" "$USER_DATA")
aws ec2 create-launch-template --launch-template-name hol-asg-cli-lt --version-description v1 \
  --launch-template-data "$LT_DATA" --query 'LaunchTemplate.LaunchTemplateId' --output text \
  --region "$REGION" --no-cli-pager
aws ec2 describe-launch-template-versions --launch-template-name hol-asg-cli-lt --versions '$Latest' \
  --query 'LaunchTemplateVersions[0].[VersionNumber,LaunchTemplateData.InstanceType,LaunchTemplateData.MetadataOptions.HttpTokens]' \
  --output text --region "$REGION" --no-cli-pager

# ---------- 4) Target group, ALB, listener ----------
TG_ARN=$(aws elbv2 create-target-group --name hol-asg-cli-tg --protocol HTTP --port 80 \
  --vpc-id "$VPC_ID" --health-check-path / --health-check-protocol HTTP \
  --query 'TargetGroups[0].TargetGroupArn' --output text --region "$REGION" --no-cli-pager)
ALB_ARN=$(aws elbv2 create-load-balancer --name hol-asg-cli-alb --subnets "$SUBNET_A" "$SUBNET_B" \
  --security-groups "$SG_ALB" --scheme internet-facing --type application \
  --query 'LoadBalancers[0].LoadBalancerArn' --output text --region "$REGION" --no-cli-pager)
aws elbv2 create-listener --load-balancer-arn "$ALB_ARN" --protocol HTTP --port 80 \
  --default-actions Type=forward,TargetGroupArn="$TG_ARN" \
  --query 'Listeners[0].ListenerArn' --output text --region "$REGION" --no-cli-pager
for i in $(seq 1 40); do
  STATE=$(aws elbv2 describe-load-balancers --names hol-asg-cli-alb --query 'LoadBalancers[0].State.Code' \
    --output text --region "$REGION" --no-cli-pager)
  [ "$STATE" = "active" ] && break
  sleep 5
done
AWS_ALB_DNS=$(aws elbv2 describe-load-balancers --names hol-asg-cli-alb \
  --query 'LoadBalancers[0].DNSName' --output text --region "$REGION" --no-cli-pager)
echo "$AWS_ALB_DNS"

# ---------- 5) Auto Scaling group ----------
aws autoscaling create-auto-scaling-group --auto-scaling-group-name hol-asg-cli-asg \
  --launch-template LaunchTemplateName=hol-asg-cli-lt,Version='$Latest' \
  --min-size 1 --max-size 3 --desired-capacity 2 \
  --vpc-zone-identifier "$SUBNET_A,$SUBNET_B" --target-group-arns "$TG_ARN" \
  --health-check-type ELB --health-check-grace-period 120 \
  --region "$REGION" --no-cli-pager
aws autoscaling describe-auto-scaling-groups --auto-scaling-group-names hol-asg-cli-asg \
  --query 'AutoScalingGroups[0].[AutoScalingGroupName,MinSize,DesiredCapacity,MaxSize,AvailabilityZones]' \
  --output text --region "$REGION" --no-cli-pager

# ---------- 6) Wait for healthy targets, then open http://<dns>/ in a browser ----------
for i in $(seq 1 40); do
  STATES=$(aws elbv2 describe-target-health --target-group-arn "$TG_ARN" \
    --query 'TargetHealthDescriptions[].TargetHealth.State' --output text --region "$REGION" --no-cli-pager)
  HEALTHY=$(echo "$STATES" | grep -o healthy | wc -l | tr -d ' ')
  echo "$STATES"
  [ "$HEALTHY" -ge 2 ] && break
  sleep 10
done

# ---------- 7) Cleanup in reverse dependency order ----------
aws autoscaling delete-auto-scaling-group --auto-scaling-group-name hol-asg-cli-asg --force-delete \
  --region "$REGION" --no-cli-pager
aws ec2 delete-launch-template --launch-template-name hol-asg-cli-lt --region "$REGION" --no-cli-pager
aws elbv2 delete-load-balancer --load-balancer-arn "$ALB_ARN" --region "$REGION" --no-cli-pager
for i in $(seq 1 24); do
  aws elbv2 describe-load-balancers --names hol-asg-cli-alb --region "$REGION" --no-cli-pager >/dev/null 2>&1 || break
  sleep 5
done
aws elbv2 delete-target-group --target-group-arn "$TG_ARN" --region "$REGION" --no-cli-pager
for i in $(seq 1 24); do
  N=$(aws ec2 describe-instances --filters Name=tag:aws:autoscaling:groupName,Values=hol-asg-cli-asg \
    Name=instance-state-name,Values=pending,running,stopping \
    --query 'Reservations[].Instances[].InstanceId' --output text --region "$REGION" | wc -w | tr -d ' ')
  [ "$N" -eq 0 ] && break
  sleep 5
done
aws ec2 delete-security-group --group-id "$SG_WEB" --region "$REGION" --no-cli-pager
aws ec2 delete-security-group --group-id "$SG_ALB" --region "$REGION" --no-cli-pager

# ---------- 8) Read-only verification (missing resources show errors/empty) ----------
aws autoscaling describe-auto-scaling-groups --auto-scaling-group-names hol-asg-cli-asg --region "$REGION" --no-cli-pager || true
aws ec2 describe-launch-templates --launch-template-names hol-asg-cli-lt --region "$REGION" --no-cli-pager || true
aws elbv2 describe-load-balancers --names hol-asg-cli-alb --region "$REGION" --no-cli-pager || true
aws elbv2 describe-target-groups --names hol-asg-cli-tg --region "$REGION" --no-cli-pager || true
aws ec2 describe-security-groups --filters Name=group-name,Values=hol-asg-cli-* --region "$REGION" --no-cli-pager
# Protected baseline must remain
aws autoscaling describe-auto-scaling-groups --auto-scaling-group-names ASG1 --query 'AutoScalingGroups[].AutoScalingGroupName' --output text --region "$REGION" --no-cli-pager
aws ec2 describe-launch-templates --launch-template-names LT1 --query 'LaunchTemplates[].LaunchTemplateName' --output text --region "$REGION" --no-cli-pager
aws elbv2 describe-target-groups --names TG-ALB TG-NLB --query 'TargetGroups[].TargetGroupName' --output text --region "$REGION" --no-cli-pager
