#!/usr/bin/env bash
# 参考：把外部 EC2 实例（已安装 ECS 代理的 AMI 或 ECS Anywhere）注册到指定 ECS 集群。
# 说明：本讲 2026 新版控制台创建的 EC2 启动类型集群由自动扩缩组托管实例，不需要手动执行本脚本；
#       此脚本用于对照理解「实例上要有 ECS 代理并指向集群」的原理，以及 ECS Anywhere 场景。
# 用法：sudo bash ecs-instance-register.sh <CLUSTER_NAME>
set -euo pipefail

CLUSTER_NAME="${1:?请传入 ECS 集群名称}"
ECS_CONFIG="/etc/ecs/ecs.config"

if [ ! -f "${ECS_CONFIG}" ]; then
  sudo mkdir -p /etc/ecs
  sudo touch "${ECS_CONFIG}"
fi

if grep -q "^ECS_CLUSTER=" "${ECS_CONFIG}"; then
  sudo sed -i "s/^ECS_CLUSTER=.*/ECS_CLUSTER=${CLUSTER_NAME}/" "${ECS_CONFIG}"
else
  echo "ECS_CLUSTER=${CLUSTER_NAME}" | sudo tee -a "${ECS_CONFIG}" > /dev/null
fi

sudo systemctl enable --now ecs 2>/dev/null || true
sudo systemctl restart ecs
echo "registered to cluster ${CLUSTER_NAME}; check: sudo systemctl status ecs"
