#!/usr/bin/env bash
# 146 AWS Copilot main flow (run on the temporary Amazon Linux 2023 demo host
# over EC2 Instance Connect). Docker, Git, and Copilot CLI are pre-installed
# off-camera; the demo app lives in ~/app and default VPC ids are in ~/lab-env.sh.
set -euo pipefail

copilot --version
docker --version
git --version
ls -la "$HOME/app"
cd "$HOME/app"

# Initialize application and service (non-interactive flags; see copilot init --help)
copilot init --app hol-b10-demo --name api --type "Load Balanced Web Service" \
  --dockerfile ./Dockerfile --deploy=false
cat copilot/api/manifest.yml

# Environment: import default VPC public subnets to avoid NAT gateway cost/time
source "$HOME/lab-env.sh"
copilot env init --name test --profile default \
  --import-vpc-id "$VPC_ID" --import-public-subnets "$PUBLIC_SUBNETS"
copilot env show --name test

# Build image locally, push to ECR, deploy Fargate service behind ALB
copilot svc deploy --name api --env test
copilot svc show --name api --env test
copilot app ls

# Cleanup: delete all app stacks and related resources
copilot app delete --name hol-b10-demo --yes
copilot app ls
