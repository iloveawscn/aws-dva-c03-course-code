#!/usr/bin/env bash
# Part 1 (142) terminal command sheet — copy from here, do not hand-type long strings.
# Section A runs in AWS CloudShell; Section B runs on the build host via EC2 Instance Connect.
set -euo pipefail

REGION="ap-northeast-1"
REPO="hol-fg-nginx"

cloudshell_part() {
  # Run in CloudShell (creates the private ECR repository)
  aws ecr create-repository --repository-name "$REPO" --region "$REGION" --image-tag-mutability MUTABLE --query 'repository.{name:repositoryName,tagMutability:imageTagMutability}' --output json
}

build_host_part() {
  # Run on build host hol-fg-build in EC2 Instance Connect terminal (user ec2-user)
  cloud-init status --wait
  systemctl is-active docker
  cd ~/app
  cat Dockerfile
  export AWS_DEFAULT_REGION=ap-northeast-1
  ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)"
  IMAGE_URI="${ACCOUNT_ID}.dkr.ecr.${AWS_DEFAULT_REGION}.amazonaws.com/${REPO}"
  docker build -t "${IMAGE_URI}:v1" -t "${IMAGE_URI}:latest" .
  docker images
  # docker login takes ONLY the registry host domain (no /repository-name suffix)
  aws ecr get-login-password --region "${AWS_DEFAULT_REGION}" | docker login --username AWS --password-stdin "${ACCOUNT_ID}.dkr.ecr.${AWS_DEFAULT_REGION}.amazonaws.com"
  docker push "${IMAGE_URI}:v1"
  docker push "${IMAGE_URI}:latest"
}
