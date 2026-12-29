#!/usr/bin/env bash
# Part 5 (157) terminal command sheet: build & push v2 image on build host, verify in CloudShell.
set -euo pipefail

REPO="hol-fg-nginx"

build_host_v2() {
  cloud-init status --wait
  cd ~/app
  diff -u index.html index-v2.html || true
  export AWS_DEFAULT_REGION=ap-northeast-1
  ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)"
  IMAGE_URI="${ACCOUNT_ID}.dkr.ecr.${AWS_DEFAULT_REGION}.amazonaws.com/${REPO}"
  cp index-v2.html index.html
  docker build -t "${IMAGE_URI}:v2" -t "${IMAGE_URI}:latest" .
  docker images
  aws ecr get-login-password --region "${AWS_DEFAULT_REGION}" | docker login --username AWS --password-stdin "${ACCOUNT_ID}.dkr.ecr.${AWS_DEFAULT_REGION}.amazonaws.com"
  docker push "${IMAGE_URI}:v2"
  docker push "${IMAGE_URI}:latest"
}

cloudshell_verify() {
  # Safe read-only queries that never print ARNs or account IDs
  aws ecs describe-services --cluster hol-fg-cluster --services hol-fg-service --region ap-northeast-1 --query 'services[0].{status:status,desired:desiredCount,running:runningCount,controller:deploymentController.type}' --output json
  aws ecs list-clusters --region ap-northeast-1 --query "clusterArns[?contains(@, 'hol-fg-cluster')]" --output text
  aws ecr describe-repositories --region ap-northeast-1 --query "repositories[?repositoryName=='hol-fg-nginx'].repositoryName" --output text
  aws elbv2 describe-load-balancers --names hol-fg-alb --region ap-northeast-1 --query 'LoadBalancers[0].State.Code' --output text
}
