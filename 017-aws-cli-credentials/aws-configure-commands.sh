#!/usr/bin/env bash
# 顶云AWS爱好者 - 017 配置 AWS CLI 凭证 演示命令清单（Amazon Linux 2023 / EC2 Instance Connect）
# 说明：本文件只写命令与占位符，不含任何真实访问密钥或账号信息。
# 交互式执行 aws configure，四项依次为：
#   AWS Access Key ID     -> 粘贴你自己的演示用户 Access Key ID（切勿提交到代码仓库）
#   AWS Secret Access Key -> 粘贴你自己的演示用户 Secret Access Key（输入时不回显）
#   Default region name   -> ap-northeast-1
#   Default output format -> json

set -euo pipefail

echo "== 1. 配置前：确认没有凭证 =="
# 预期：Unable to locate credentials. You can configure credentials by running "aws configure".
aws s3 ls || true

echo "== 2. 交互式配置（按提示逐项输入） =="
echo "请手动运行：aws configure"
echo "  AWS Access Key ID     : <ACCESS_KEY_ID>（替换为你的演示访问密钥 ID）"
echo "  AWS Secret Access Key : <SECRET_ACCESS_KEY>（替换为你的演示私有访问密钥）"
echo "  Default region name   : ap-northeast-1"
echo "  Default output format : json"

echo "== 3. 配置后：验证认证通过但尚无权限 =="
# 预期：An error occurred (AccessDenied) when calling the ListBuckets operation: Access Denied
aws s3 ls || true

echo "== 4. 附加 AmazonS3ReadOnlyAccess 之后：验证成功（空输出、退出码 0） =="
echo "请先在 IAM 控制台给用户直接附加 AmazonS3ReadOnlyAccess，再运行：aws s3 ls"

echo "== 5. 查看配置与凭证文件结构（注意保护 credentials 中的密钥） =="
echo "ls -la ~/.aws"
echo "cat ~/.aws/config"
echo "cat ~/.aws/credentials"

echo "== 6. 清理实例端凭证 =="
echo "rm -rf ~/.aws"
echo "aws s3 ls   # 预期回到 Unable to locate credentials"

echo "完成：命令清单结束；IAM 端访问密钥停用与删除在控制台执行，或使用 cleanup.sh 复核/清理。"
