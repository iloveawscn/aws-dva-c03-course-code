#!/usr/bin/env bash
# 140 AWS CLI equivalent workflow for the on-camera console demo (Amazon ECS + AWS Fargate + ALB).
# Prerequisites (created off camera by prep_140.py --apply):
#   IAM role hol-b11-ecs-task-exec, SG hol-b11-ecs-alb-sg, SG hol-b11-ecs-task-sg in the default VPC.
# All commands use --region ap-northeast-1 and --no-cli-pager; ARN outputs are filtered.
set -euo pipefail

REGION="ap-northeast-1"
export AWS_DEFAULT_REGION="$REGION"
CLUSTER="hol-b11-ecs-cluster"
FAMILY="hol-b11-web-task"
SERVICE="hol-b11-web-service"
TG="hol-b11-ecs-tg"
ALB="hol-b11-ecs-alb"
ROLE="hol-b11-ecs-task-exec"
SG_ALB_NAME="hol-b11-ecs-alb-sg"
SG_TASK_NAME="hol-b11-ecs-task-sg"

VPC_ID=$(aws ec2 describe-vpcs --filters Name=isDefault,Values=true --query 'Vpcs[0].VpcId' --output text --region "$REGION" --no-cli-pager)
mapfile -t SUBNETS < <(aws ec2 describe-subnets --filters Name=vpc-id,Values="$VPC_ID" Name=default-for-az,Values=true \
  --query 'Subnets[].[AvailabilityZone,SubnetId]' --output text --region "$REGION" --no-cli-pager | sort | awk 'NR<=2{print $2}')
SG_ALB=$(aws ec2 describe-security-groups --filters Name=vpc-id,Values="$VPC_ID" Name=group-name,Values="$SG_ALB_NAME" \
  --query 'SecurityGroups[0].GroupId' --output text --region "$REGION" --no-cli-pager)
SG_TASK=$(aws ec2 describe-security-groups --filters Name=vpc-id,Values="$VPC_ID" Name=group-name,Values="$SG_TASK_NAME" \
  --query 'SecurityGroups[0].GroupId' --output text --region "$REGION" --no-cli-pager)
ROLE_ARN=$(aws iam get-role --role-name "$ROLE" --query 'Role.Arn' --output text --no-cli-pager)

# ---------- 1) Cluster (Fargate only) ----------
aws ecs create-cluster --cluster-name "$CLUSTER" --capacity-providers FARGATE \
  --region "$REGION" --no-cli-pager --query 'cluster.clusterName' --output text

# ---------- 2) Task definition: render placeholder ARN into a temp file (never printed) ----------
RENDERED="$(mktemp)"
python3 - "$ROLE_ARN" "$RENDERED" <<'PY'
import json, sys
role_arn, out = sys.argv[1], sys.argv[2]
d = json.load(open("taskdef.json", encoding="utf-8"))
d["executionRoleArn"] = role_arn
open(out, "w", encoding="utf-8").write(json.dumps(d))
PY
aws ecs register-task-definition --cli-input-json "file://${RENDERED}" --region "$REGION" --no-cli-pager \
  --query 'taskDefinition.[family,revision,cpu,memory,networkMode]' --output text
rm -f "$RENDERED"

# ---------- 3) Optional single-task check (then stop it) ----------
TASK_ARN=$(aws ecs run-task --cluster "$CLUSTER" --launch-type FARGATE --task-definition "$FAMILY" \
  --count 1 --region "$REGION" --no-cli-pager \
  --network-configuration "awsvpcConfiguration={subnets=[${SUBNETS[0]},${SUBNETS[1]}],securityGroups=[$SG_TASK],assignPublicIp=ENABLED}" \
  --query 'tasks[0].taskArn' --output text)
aws ecs wait tasks-running --cluster "$CLUSTER" --tasks "$TASK_ARN" --region "$REGION"
aws ecs stop-task --cluster "$CLUSTER" --task "$TASK_ARN" --reason "single-task check" --region "$REGION" --no-cli-pager \
  --query 'task.[lastStatus,stoppedReason]' --output text
aws ecs wait tasks-stopped --cluster "$CLUSTER" --tasks "$TASK_ARN" --region "$REGION"

# ---------- 4) Target group (IP targets) and ALB ----------
TG_ARN=$(aws elbv2 create-target-group --name "$TG" --protocol HTTP --port 80 --target-type ip \
  --vpc-id "$VPC_ID" --health-check-path / --region "$REGION" --no-cli-pager \
  --query 'TargetGroups[0].TargetGroupArn' --output text)
ALB_ARN=$(aws elbv2 create-load-balancer --name "$ALB" --type application --scheme internet-facing \
  --subnets "${SUBNETS[0]}" "${SUBNETS[1]}" --security-groups "$SG_ALB" \
  --region "$REGION" --no-cli-pager --query 'LoadBalancers[0].LoadBalancerArn' --output text)
aws elbv2 create-listener --load-balancer-arn "$ALB_ARN" --protocol HTTP --port 80 \
  --default-actions Type=forward,TargetGroupArn="$TG_ARN" --region "$REGION" --no-cli-pager \
  --query 'Listeners[0].ListenerArn' --output text >/dev/null
aws elbv2 wait load-balancer-available --load-balancers "$ALB_ARN" --region "$REGION"

# ---------- 5) ECS service attached to the existing ALB and target group ----------
aws ecs create-service --cluster "$CLUSTER" --service-name "$SERVICE" --task-definition "$FAMILY" \
  --desired-count 1 --launch-type FARGATE --region "$REGION" --no-cli-pager \
  --network-configuration "awsvpcConfiguration={subnets=[${SUBNETS[0]},${SUBNETS[1]}],securityGroups=[$SG_TASK],assignPublicIp=ENABLED}" \
  --load-balancers "targetGroupArn=$TG_ARN,containerName=web,containerPort=80" \
  --query 'service.[serviceName,status,desiredCount]' --output text
aws ecs wait services-stable --cluster "$CLUSTER" --services "$SERVICE" --region "$REGION"

# ---------- 6) Verify target health and the real ALB page (DNS name) ----------
aws elbv2 describe-target-health --target-group-arn "$TG_ARN" --region "$REGION" --no-cli-pager \
  --query 'TargetHealthDescriptions[].TargetHealth.State' --output text
ALB_DNS=$(aws elbv2 describe-load-balancers --names "$ALB" --query 'LoadBalancers[0].DNSName' --output text --region "$REGION" --no-cli-pager)
echo "$ALB_DNS"
# curl "http://${ALB_DNS}/" | head -n 5

# ---------- 7) Cleanup in reverse dependency order ----------
aws ecs update-service --cluster "$CLUSTER" --service "$SERVICE" --desired-count 0 --region "$REGION" --no-cli-pager >/dev/null
aws ecs delete-service --cluster "$CLUSTER" --service "$SERVICE" --force --region "$REGION" --no-cli-pager \
  --query 'service.status' --output text
aws elbv2 delete-load-balancer --load-balancer-arn "$ALB_ARN" --region "$REGION" --no-cli-pager
aws elbv2 wait load-balancers-deleted --load-balancers "$ALB_ARN" --region "$REGION"
aws elbv2 delete-target-group --target-group-arn "$TG_ARN" --region "$REGION" --no-cli-pager
aws ecs delete-cluster --cluster "$CLUSTER" --region "$REGION" --no-cli-pager --query 'cluster.status' --output text
for arn in $(aws ecs list-task-definitions --family-prefix "$FAMILY" --status ACTIVE --query 'taskDefinitionArns[]' --output text --region "$REGION" --no-cli-pager); do
  aws ecs deregister-task-definition --task-definition "$arn" --region "$REGION" --no-cli-pager --query 'taskDefinition.status' --output text
done
aws ec2 delete-security-group --group-id "$SG_TASK" --region "$REGION" --no-cli-pager
aws ec2 delete-security-group --group-id "$SG_ALB" --region "$REGION" --no-cli-pager
aws iam detach-role-policy --role-name "$ROLE" --policy-arn arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy --no-cli-pager
aws iam delete-role --role-name "$ROLE" --no-cli-pager

# ---------- 8) Read-only verification (expected: empty for lab resources; baseline still present) ----------
aws ecs list-clusters --query 'clusterArns[?contains(@, `hol-b11-ecs-`)]' --output text --region "$REGION" --no-cli-pager
aws elbv2 describe-load-balancers --names "$ALB" --region "$REGION" --no-cli-pager 2>&1 | head -n 2 || true
aws ec2 describe-security-groups --filters "Name=group-name,Values=hol-b11-ecs-*" --query 'SecurityGroups[].GroupName' --output text --region "$REGION" --no-cli-pager
aws iam get-role --role-name ecsTaskExecutionRole --query 'Role.RoleName' --output text --no-cli-pager
aws iam get-role --role-name AWSServiceRoleForECS --query 'Role.RoleName' --output text --no-cli-pager
echo "verify-done"
