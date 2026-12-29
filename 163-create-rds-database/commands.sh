#!/usr/bin/env bash
# 163 read-only verification and cleanup commands for Amazon RDS (hol-b11-rds-*).
# Use these after the console demo to confirm zero residue and protected baseline presence.
set -euo pipefail

REGION="ap-northeast-1"
export AWS_DEFAULT_REGION="$REGION"
DB_ID="hol-b11-rds-mysql"

# ---------- 1) Read-only check of the lesson instance (empty after cleanup) ----------
aws rds describe-db-instances --query "DBInstances[?starts_with(DBInstanceIdentifier, 'hol-b11-rds')].[DBInstanceIdentifier,DBInstanceStatus,Engine,DBInstanceClass,PubliclyAccessible,StorageEncrypted]" \
  --output text --region "$REGION" --no-cli-pager

# ---------- 2) Read-only check of snapshots (empty after cleanup) ----------
aws rds describe-db-snapshots --query "DBSnapshots[?starts_with(DBSnapshotIdentifier, 'hol-b11-rds')].[DBSnapshotIdentifier,Status,SnapshotType]" \
  --output text --region "$REGION" --no-cli-pager
aws rds describe-db-instance-automated-backups --query "DBInstanceAutomatedBackups[?starts_with(DBInstanceIdentifier, 'hol-b11-rds')].DBInstanceIdentifier" \
  --output text --region "$REGION" --no-cli-pager

# ---------- 3) Optional CLI delete (skip final snapshot, delete automated backups) ----------
# aws rds delete-db-instance --db-instance-identifier "$DB_ID" --skip-final-snapshot --delete-automated-backups --region "$REGION" --no-cli-pager
# aws rds wait db-instance-deleted --db-instance-identifier "$DB_ID" --region "$REGION"

# ---------- 4) Protected baseline must remain ----------
aws logs describe-log-groups --log-group-name-prefix RDSOSMetrics --query 'logGroups[].logGroupName' --output text --region "$REGION" --no-cli-pager
aws ec2 describe-security-groups --filters Name=group-name,Values=hol-b11-rds-sg --query 'SecurityGroups[].GroupName' --output text --region "$REGION" --no-cli-pager
aws ec2 describe-vpcs --filters Name=isDefault,Values=true --query 'Vpcs[].VpcId' --output text --region "$REGION" --no-cli-pager
echo "verify-done"
