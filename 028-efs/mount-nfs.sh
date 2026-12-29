#!/usr/bin/env bash
# 用普通 NFS 客户端挂载 EFS（在每台 Amazon Linux 2023 实例上执行）
# 用法：bash mount-nfs.sh <EFS-DNS-NAME>
# 示例：bash mount-nfs.sh fs-0123456789abcdef0.efs.ap-northeast-1.amazonaws.com
set -euo pipefail

EFS_DNS="${1:?请传入 EFS DNS 名称，例如 fs-xxxx.efs.ap-northeast-1.amazonaws.com}"
MOUNT_POINT="${HOME}/efs-mount"

# 1) 建挂载点
mkdir -p "${MOUNT_POINT}"

# 2) 安装 NFS 客户端（Amazon Linux 2023 使用 dnf）
sudo dnf install -y nfs-utils

# 3) 用 nfs4 挂载 EFS
sudo mount -t nfs4 \
  -o nfsvers=4.1,rsize=1048576,wsize=1048576,hard,timeo=600,retrans=2,noresvport \
  "${EFS_DNS}:/" "${MOUNT_POINT}"

# 4) 验证
cd "${MOUNT_POINT}"
sudo touch "instance-$(hostname).txt"
ls -l
