#!/usr/bin/env bash
# 163 AWS CLI reference: create and delete an Amazon RDS for MySQL instance (db.t4g.micro, single-AZ, no public access).
# Uses --manage-master-user-password so no plaintext password is stored in this script.
# All commands use --region ap-northeast-1 and --no-cli-pager.
set -euo pipefail

REGION="ap-northeast-1"
export AWS_DEFAULT_REGION="$REGION"
DB_ID="hol-b11-rds-mysql"
SG_NAME="hol-b11-rds-sg"

VPC_ID=$(aws ec2 describe-vpcs --filters Name=isDefault,Values=true --query 'Vpcs[0].VpcId' --output text --region "$REGION" --no-cli-pager)
SG_ID=$(aws ec2 describe-security-groups --filters Name=vpc-id,Values="$VPC_ID" Name=group-name,Values="$SG_NAME" \
  --query 'SecurityGroups[0].GroupId' --output text --region "$REGION" --no-cli-pager)

# ---------- 1) Create the database instance (console default engine version for the MySQL 8.4 series) ----------
# Omit --engine-version to use the current default for the selected engine in the Region.
aws rds create-db-instance --db-instance-identifier "$DB_ID" \
  --engine mysql --db-instance-class db.t4g.micro --allocated-storage 20 --storage-type gp3 \
  --storage-encrypted --no-publicly-accessible --no-multi-az --backup-retention-period 1 \
  --db-name appdb --master-username holadmin --manage-master-user-password \
  --vpc-security-group-ids "$SG_ID" --no-deletion-protection \
  --region "$REGION" --no-cli-pager \
  --query 'DBInstance.[DBInstanceIdentifier,DBInstanceClass,Engine,EngineVersion,PubliclyAccessible,StorageEncrypted]' --output text
aws rds wait db-instance-available --db-instance-identifier "$DB_ID" --region "$REGION"
aws rds describe-db-instances --db-instance-identifier "$DB_ID" --region "$REGION" --no-cli-pager \
  --query 'DBInstances[0].[DBInstanceStatus,Endpoint.Address,Endpoint.Port,PubliclyAccessible,StorageType,AllocatedStorage,BackupRetentionPeriod]' --output text

# ---------- 2) Cleanup: delete without final snapshot and delete automated backups ----------
aws rds delete-db-instance --db-instance-identifier "$DB_ID" --skip-final-snapshot --delete-automated-backups \
  --region "$REGION" --no-cli-pager --query 'DBInstance.DBInstanceStatus' --output text
aws rds wait db-instance-deleted --db-instance-identifier "$DB_ID" --region "$REGION"

# ---------- 3) Remove the lesson security group and verify no snapshots remain ----------
SG_ID=$(aws ec2 describe-security-groups --filters Name=vpc-id,Values="$VPC_ID" Name=group-name,Values="$SG_NAME" \
  --query 'SecurityGroups[0].GroupId' --output text --region "$REGION" --no-cli-pager 2>/dev/null || true)
if [ -n "$SG_ID" ] && [ "$SG_ID" != "None" ]; then
  aws ec2 delete-security-group --group-id "$SG_ID" --region "$REGION" --no-cli-pager
fi
aws rds describe-db-snapshots --include-shared --query "DBSnapshots[?starts_with(DBSnapshotIdentifier, 'hol-b11-rds')].DBSnapshotIdentifier" \
  --output text --region "$REGION" --no-cli-pager
echo "verify-done"
