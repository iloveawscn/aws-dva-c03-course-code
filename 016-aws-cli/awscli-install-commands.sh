#!/usr/bin/env bash
# 顶云AWS爱好者 - 016 安装 AWS CLI 演示命令清单（Ubuntu 24.04 LTS / EC2 Instance Connect）
# 说明：本文件是录制与复现用的命令清单，不包含任何凭证或账号信息。
# 主路径：在 Ubuntu 24.04 LTS 实例上用 snap 安装 AWS CLI 第二版。
# 回退路径：如果 snap 不可用，按 AWS 官方文档复制 Linux 压缩包安装命令（下载 -> 解压 -> sudo ./aws/install）。

set -euo pipefail

echo "== 1. 确认当前没有安装 AWS CLI =="
# 预期：command not found（Ubuntu 24.04 LTS 默认未预装）
aws --version || true

echo "== 2. 用 snap 安装 AWS CLI 第二版 =="
# 预期：安装 aws-cli 包并完成挂载；耗时约数十秒
sudo snap install aws-cli --classic

echo "== 3. 验证版本 =="
# 预期：aws-cli/2.x.x ...（开头为 aws-cli/2）
aws --version

echo "== 4. 查看帮助入口（关闭分页器，截取前 20 行） =="
# 预期：出现 AWS CLI 的用法、选项与可用服务列表
AWS_PAGER="" aws --help | head -20

echo "== 5. 验证无凭证报错 =="
# 预期：Unable to locate credentials. You can configure credentials by running "aws configure".
aws s3 ls || true

echo "完成：AWS CLI 第二版已安装；凭证配置在后续实验（aws configure）中完成。"
