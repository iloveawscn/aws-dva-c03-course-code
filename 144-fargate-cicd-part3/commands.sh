#!/usr/bin/env bash
# Part 3 (144) CloudShell terminal command sheet.
# Upload part3-cloudshell.zip to CloudShell first (Actions -> Upload file).
set -euo pipefail

REGION="ap-northeast-1"

cs_part3() {
  ls -la part3-cloudshell.zip
  mkdir -p ~/hol-fg-part3
  python3 -m zipfile -e part3-cloudshell.zip ~/hol-fg-part3
  cd ~/hol-fg-part3
  cat create-service.json
  python3 render_inputs.py --part 3
  aws ecs create-service --cluster hol-fg-cluster --service-name hol-fg-service --cli-input-json file://create-service.ready.json --region "$REGION" --query 'service.{name:serviceName,status:status,desired:desiredCount,controller:deploymentController.type}' --output json
  aws ecs describe-services --cluster hol-fg-cluster --services hol-fg-service --region "$REGION" --query 'services[0].{status:status,desired:desiredCount,running:runningCount,controller:deploymentController.type}' --output json
}
