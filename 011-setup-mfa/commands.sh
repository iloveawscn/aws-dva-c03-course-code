#!/usr/bin/env bash
# 011 AWS CLI reference for IAM user + virtual MFA device lifecycle (demo user only).
# WARNING: this script operates ONLY on the dedicated demo user hol-b11-mfa-demo.
# Never run it against root or a real IAM user. Never commit QR/seed files or verification codes.
set -euo pipefail

DEMO_USER="hol-b11-mfa-demo"
DEVICE_NAME="hol-b11-auth-app"

# ---------- 1) Create the dedicated demo user (idempotent when run once) ----------
aws iam create-user --user-name "$DEMO_USER" --no-cli-pager \
  --query 'User.[UserName,CreateDate]' --output text

# ---------- 2) Create a virtual MFA device and write ONLY the QR/bootstrapping secret to a local temp file ----------
# The CLI prompts for two consecutive six-digit codes from your authenticator app.
# Delete the local QR file right after scanning; never store it in a repository.
#   aws iam create-virtual-mfa-device --virtual-mfa-device-name "$DEVICE_NAME" \
#     --outfile /tmp/hol-b11-mfa-qr.png --bootstrap-method QRCodePNG --no-cli-pager
#   # scan /tmp/hol-b11-mfa-qr.png with the demo authenticator, then enter two consecutive codes when prompted
#   rm -f /tmp/hol-b11-mfa-qr.png

# ---------- 3) Read-only inspection ----------
aws iam list-mfa-devices --user-name "$DEMO_USER" --no-cli-pager \
  --query 'MFADevices[].[UserName,SerialNumber,EnableDate]' --output text
aws iam list-access-keys --user-name "$DEMO_USER" --no-cli-pager \
  --query 'AccessKeyMetadata[].AccessKeyId' --output text
aws iam list-attached-user-policies --user-name "$DEMO_USER" --no-cli-pager \
  --query 'AttachedPolicies[].PolicyName' --output text

# ---------- 4) Cleanup: deactivate/delete MFA device, login profile, and demo user ----------
for serial in $(aws iam list-mfa-devices --user-name "$DEMO_USER" --no-cli-pager \
  --query 'MFADevices[].SerialNumber' --output text); do
  aws iam deactivate-mfa-device --user-name "$DEMO_USER" --serial-number "$serial" --no-cli-pager
  case "$serial" in
    arn:aws:iam::*:mfa/"$DEVICE_NAME")
      aws iam delete-virtual-mfa-device --serial-number "$serial" --no-cli-pager || true
      ;;
  esac
done
aws iam delete-login-profile --user-name "$DEMO_USER" --no-cli-pager 2>/dev/null || true
aws iam delete-user --user-name "$DEMO_USER" --no-cli-pager
echo "verify-done"

# The demo user must not exist after cleanup (expected: NoSuchEntity error).
aws iam get-user --user-name "$DEMO_USER" --no-cli-pager 2>&1 | head -n 2 || true
# Protected baseline roles must remain untouched.
aws iam get-role --role-name hol-cli-overview-role --query 'Role.RoleName' --output text --no-cli-pager
aws iam get-role --role-name aws-lab-ops --query 'Role.RoleName' --output text --no-cli-pager
