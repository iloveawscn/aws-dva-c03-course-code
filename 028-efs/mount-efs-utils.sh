#!/usr/bin/env bash
# 文件系统策略强制传输中加密后，用 amazon-efs-utils 挂载助手加 TLS 挂载 EFS
# 用法：bash mount-efs-utils.sh <FS-ID>
# 示例：bash mount-efs-utils.sh fs-0123456789abcdef0
set -euo pipefail

FS_ID="${1:?请传入 EFS 文件系统 ID，例如 fs-xxxx}"
MOUNT_POINT="${HOME}/efs-mount"

# 1) 安装 EFS 挂载助手（Amazon Linux 2023 官方仓库自带）
sudo dnf install -y amazon-efs-utils

# 2) 如果之前用普通 NFS 挂载过，先卸载（不要在挂载目录里执行）
cd "${HOME}"
if mountpoint -q "${MOUNT_POINT}"; then
  sudo umount "${MOUNT_POINT}"
fi

# 3) 用 EFS 挂载助手 + TLS 重新挂载
mkdir -p "${MOUNT_POINT}"
sudo mount -t efs -o tls "${FS_ID}:/" "${MOUNT_POINT}"

# 4) 验证原有数据仍在
ls -l "${MOUNT_POINT}"
