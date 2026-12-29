#!/usr/bin/env bash
# Build and push a demo web image to ECR with both a version tag and latest.
# Usage on build host (or any Docker host with AWS CLI v2):
#   bash build-push.sh v1
#   bash build-push.sh v2
set -euo pipefail

TAG="${1:-v1}"
if [[ ! "$TAG" =~ ^[a-zA-Z0-9._-]{1,32}$ ]]; then
  echo "invalid tag format" >&2
  exit 2
fi

REGION="${AWS_DEFAULT_REGION:-ap-northeast-1}"
REPO_NAME="${ECR_REPO_NAME:-hol-fg-nginx}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP_DIR="${APP_DIR:-/home/ec2-user/app}"
if [[ ! -d "$APP_DIR" ]]; then
  APP_DIR="$SCRIPT_DIR"
fi

ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text --region "$REGION")"
# Registry login host is ONLY the registry domain (never append /repository-name to docker login).
REGISTRY_HOST="${ACCOUNT_ID}.dkr.ecr.${REGION}.amazonaws.com"
IMAGE_URI="${REGISTRY_HOST}/${REPO_NAME}"

cd "$APP_DIR"
# If a version-specific HTML page exists (index-v2.html for v2, etc.), use it as index.html.
if [[ -f "index-${TAG}.html" ]]; then
  cp "index-${TAG}.html" index.html
fi

echo "Logging in to ECR registry endpoint for region $REGION ..."
aws ecr get-login-password --region "$REGION" | docker login --username AWS --password-stdin "$REGISTRY_HOST"

echo "Building image for tag $TAG ..."
docker build -t "${IMAGE_URI}:${TAG}" -t "${IMAGE_URI}:latest" .

echo "Pushing version tag and latest tag ..."
docker push "${IMAGE_URI}:${TAG}"
docker push "${IMAGE_URI}:latest"

echo "Push completed. Local image summary:"
docker image inspect --format 'image_id={{.Id}} size_bytes={{.Size}}' "${IMAGE_URI}:${TAG}"
