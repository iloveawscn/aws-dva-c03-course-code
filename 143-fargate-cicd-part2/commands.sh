#!/usr/bin/env bash
# Part 2 (143) CloudShell terminal command sheet.
# Upload part2-cloudshell.zip to CloudShell first (Actions -> Upload file).
set -euo pipefail

REGION="ap-northeast-1"

cs_part2() {
  ls -la part2-cloudshell.zip
  mkdir -p ~/hol-fg-part2
  python3 -m zipfile -e part2-cloudshell.zip ~/hol-fg-part2
  cd ~/hol-fg-part2
  python3 render_inputs.py --part 2
  aws ecs register-task-definition --cli-input-json file://taskdef.ready.json --region "$REGION" --query 'taskDefinition.{family:family,revision:revision,status:status,cpu:cpu,memory:memory}' --output json
  aws ecs describe-task-definition --task-definition hol-fg-task --region "$REGION" --query 'taskDefinition.{family:family,revision:revision,networkMode:networkMode,compat:requiresCompatibilities,cpu:cpu,memory:memory,container:containerDefinitions[0].name,containerPort:containerDefinitions[0].portMappings[0].containerPort}' --output json
}
