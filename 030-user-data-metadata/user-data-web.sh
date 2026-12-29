#!/bin/bash
# Amazon Linux 2023 用户数据示例：安装 httpd，并用 IMDSv2 读取实例元数据写入网页。
# 说明：脚本不含任何硬编码凭据、密码或访问密钥；只使用短期有效的 IMDSv2 会话令牌。
set -euo pipefail

# 1) 安装并启动网页服务器（Amazon Linux 2023 使用 dnf）
dnf install -y httpd
systemctl start httpd
systemctl enable httpd

# 2) 用 IMDSv2 获取会话令牌（默认仅允许 V2 的实例必须走这一步）
TOKEN=$(curl -s -X PUT "http://169.254.169.254/latest/api/token" \
  -H "X-aws-ec2-metadata-token-ttl-seconds: 21600")

# 3) 带令牌读取实例元数据
INSTANCE_ID=$(curl -s -H "X-aws-ec2-metadata-token: ${TOKEN}" \
  http://169.254.169.254/latest/meta-data/instance-id)
AMI_ID=$(curl -s -H "X-aws-ec2-metadata-token: ${TOKEN}" \
  http://169.254.169.254/latest/meta-data/ami-id)
INSTANCE_TYPE=$(curl -s -H "X-aws-ec2-metadata-token: ${TOKEN}" \
  http://169.254.169.254/latest/meta-data/instance-type)

# 4) 生成网页
cat > /var/www/html/index.html <<EOF
<!DOCTYPE html>
<html lang="zh-CN">
<head>
  <meta charset="utf-8">
  <title>实例元数据</title>
</head>
<body>
  <h1>实例元数据</h1>
  <p>Instance ID: ${INSTANCE_ID}</p>
  <p>AMI ID: ${AMI_ID}</p>
  <p>Instance Type: ${INSTANCE_TYPE}</p>
</body>
</html>
EOF

# 5) 输出网页文件确认内容
cat /var/www/html/index.html
