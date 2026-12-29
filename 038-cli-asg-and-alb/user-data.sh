#!/bin/bash
# 038 instance user-data template (runs as root via cloud-init on first boot).
# Installs Apache httpd, starts it, reads instance id + AZ through IMDSv2 token,
# and writes a static demo page. IMDSv2 is enforced by the launch template.
set -euo pipefail

dnf install -y httpd
systemctl enable --now httpd

TOKEN=$(curl -sS -X PUT "http://169.254.169.254/latest/api/token" \
  -H "X-aws-ec2-metadata-token-ttl-seconds: 300")
INSTANCE_ID=$(curl -sS -H "X-aws-ec2-metadata-token: $TOKEN" \
  http://169.254.169.254/latest/meta-data/instance-id)
AVAILABILITY_ZONE=$(curl -sS -H "X-aws-ec2-metadata-token: $TOKEN" \
  http://169.254.169.254/latest/meta-data/placement/availability-zone)

cat > /var/www/html/index.html <<EOF
<!doctype html>
<html lang="zh-CN">
<head>
  <meta charset="utf-8">
  <title>Auto Scaling CLI Demo</title>
  <style>
    * { box-sizing: border-box; }
    body {
      margin: 0; min-height: 100vh; display: flex; align-items: center; justify-content: center;
      background: linear-gradient(135deg, #eef4ff 0%, #f8fafc 100%);
      font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", "PingFang SC", "Microsoft YaHei", sans-serif;
      color: #17233a;
    }
    .card {
      width: min(680px, 88vw); background: #ffffff; border-radius: 22px; padding: 46px 50px;
      box-shadow: 0 22px 60px rgba(24, 55, 110, 0.16); border: 1px solid #d7e3f4; text-align: center;
    }
    .badge {
      display: inline-block; padding: 10px 22px; border-radius: 999px; background: #0f766e;
      color: #ffffff; font-size: 20px; font-weight: 700; letter-spacing: 0.06em;
    }
    h1 { margin: 26px 0 12px; font-size: 34px; line-height: 1.3; }
    p { margin: 10px 0; font-size: 17px; line-height: 1.7; color: #35506e; }
    .meta { margin-top: 28px; padding-top: 20px; border-top: 1px dashed #c4d5ea; font-size: 14px; color: #5a7390; }
  </style>
</head>
<body>
  <main class="card">
    <span class="badge">VERSION: asg-cli</span>
    <h1>Hello from Auto Scaling Group</h1>
    <p>Instance: ${INSTANCE_ID}</p>
    <p>Availability Zone: ${AVAILABILITY_ZONE}</p>
    <p>Served by Amazon Linux 2023 behind an Application Load Balancer.</p>
    <div class="meta">Built with AWS CLI: launch template + target group + ALB + Auto Scaling group</div>
  </main>
</body>
</html>
EOF

echo "user-data finished for ${INSTANCE_ID} in ${AVAILABILITY_ZONE}"
