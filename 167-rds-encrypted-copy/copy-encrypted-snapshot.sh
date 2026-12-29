#!/usr/bin/env bash
# 参考：用 AWS CLI 走完「快照 → 复制并加密 → 从加密快照还原」链路。
# 说明：控制台演示已覆盖同样步骤；本脚本供学员对照理解，所有参数均为占位符。
# 用法：bash copy-encrypted-snapshot.sh <源实例标识符> <未加密快照名> <加密快照名> <还原实例标识符>
set -euo pipefail

REGION="${AWS_DEFAULT_REGION:-ap-northeast-1}"
SRC_DB="${1:?请传入未加密 RDS 实例标识符}"
PLAIN_SNAP="${2:?请传入未加密快照标识符}"
ENC_SNAP="${3:?请传入加密快照标识符}"
NEW_DB="${4:?请传入还原的新实例标识符}"

echo "1) 创建手动快照（继承原实例加密状态：未加密）"
aws rds create-db-snapshot --region "$REGION" \
  --db-instance-identifier "$SRC_DB" \
  --db-snapshot-identifier "$PLAIN_SNAP"
aws rds wait db-snapshot-available --region "$REGION" --db-snapshot-identifier "$PLAIN_SNAP"

echo "2) 复制快照并开启加密（KMS 密钥保持默认 aws/rds）"
aws rds copy-db-snapshot --region "$REGION" \
  --source-db-snapshot-identifier "$PLAIN_SNAP" \
  --target-db-snapshot-identifier "$ENC_SNAP" \
  --kms-key-id alias/aws/rds
aws rds wait db-snapshot-available --region "$REGION" --db-snapshot-identifier "$ENC_SNAP"

echo "3) 从加密快照还原新实例（新实例、新端点）"
aws rds restore-db-instance-from-db-snapshot --region "$REGION" \
  --db-instance-identifier "$NEW_DB" \
  --db-snapshot-identifier "$ENC_SNAP" \
  --db-instance-class db.t4g.micro \
  --no-publicly-accessible
aws rds wait db-instance-available --region "$REGION" --db-instance-identifier "$NEW_DB"

echo "完成：请到控制台确认 $NEW_DB 的「配置」页签显示存储加密已启用；演示后记得删除实例与两个快照。"
