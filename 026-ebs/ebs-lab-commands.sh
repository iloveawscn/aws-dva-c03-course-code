#!/usr/bin/env bash
# 顶云AWS爱好者 - 026 创建并挂载 EBS 卷 演示命令清单（Amazon Linux 2023 / EC2 Instance Connect）
# 说明：
#   - 设备名必须以 `sudo lsblk -e 7` 实际输出为准；Nitro 实例（t3）通常为 /dev/nvme1n1，老式显示为 /dev/xvdf。
#   - 下面用 DATA_DEVICE 变量；录制前按 lsblk 实际输出赋值。
#   - 本文件不含任何账号 ID、密钥或外部网址。

set -euo pipefail

DATA_DEVICE="${DATA_DEVICE:-/dev/nvme1n1}"   # 按 lsblk 实际输出替换；可能是 /dev/nvme1n1 或 /dev/xvdf

echo "== 在 hol-ebs-a 上执行（数据卷 hol-ebs-data-a 已附加） =="
echo "1) 查看块设备（排除 loop 回环设备）"
sudo lsblk -e 7

echo "2) 在数据盘上创建 ext4 文件系统"
sudo mkfs -t ext4 "$DATA_DEVICE"

echo "3) 创建挂载点并挂载"
sudo mkdir -p /data
sudo mount "$DATA_DEVICE" /data
df -h /data

echo "4) 写入 /etc/fstab 使挂载持久化（nofail 防止盘不在时阻塞启动）"
echo "${DATA_DEVICE} /data ext4 defaults,nofail 0 2" | sudo tee -a /etc/fstab
cat /etc/fstab

echo "5) 写入演示数据"
cd /data
sudo touch testfile.txt
sudo mkdir -p myfolder
ls -la /data

echo "== 在 hol-ebs-b 上执行（数据卷 hol-ebs-data-b 由快照 hol-ebs-snap 创建并附加） =="
echo "1) 确认 10 GiB 数据盘设备名"
sudo lsblk -e 7

echo "2) 快照已带 ext4 文件系统：不再 mkfs，直接创建挂载点并挂载"
sudo mkdir -p /data
sudo mount "$DATA_DEVICE" /data

echo "3) 验证跨可用区迁移的数据"
cd /data
ls -la /data
# 预期：testfile.txt 与 myfolder 都在（数据随快照跨可用区迁移成功）
