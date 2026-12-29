#!/usr/bin/env bash
# 058 收尾清理：禁用分配并等待已禁用 → 删除分配 → 删除 OAC → 清空并删除三个桶 → 只读复核
# 用法：SUFFIX=20261223 bash cleanup.sh（默认取当天日期）
set -euo pipefail

REGION="${AWS_DEFAULT_REGION:-ap-northeast-1}"
SUFFIX="${SUFFIX:-$(date +%Y%m%d)}"
STATIC_BUCKET="demo-static-site-${SUFFIX}"
JPG_BUCKET="demo-jpg-${SUFFIX}"
PDF_BUCKET="demo-pdf-${SUFFIX}"
OAC_NAME="demo-oac"
COMMENT="demo-cloudfront-cache-behavior-058"

# 1) 按描述查找分配：禁用 → 等待已禁用（Status=Deployed 且 Enabled=False）→ 删除
DIST_IDS=$(aws cloudfront list-distributions --query "DistributionList.Items[?Comment=='${COMMENT}'].Id" --output text 2>/dev/null || true)
for id in $DIST_IDS; do
  if [ -z "$id" ] || [ "$id" = "None" ]; then
    continue
  fi
  TMP=$(mktemp -d)
  aws cloudfront get-distribution-config --id "$id" --output json > "$TMP/cfg.json"
  ETAG=$(python3 -c "import json;print(json.load(open('$TMP/cfg.json'))['ETag'])")
  python3 - "$TMP/cfg.json" "$TMP/disabled.json" <<'PY'
import json
import sys

data = json.load(open(sys.argv[1]))
cfg = data["DistributionConfig"]
cfg["Enabled"] = False
json.dump(cfg, open(sys.argv[2], "w"))
PY
  aws cloudfront update-distribution --id "$id" --if-match "$ETAG" \
    --distribution-config "file://$TMP/disabled.json" >/dev/null
  for i in $(seq 1 60); do
    STATUS=$(aws cloudfront get-distribution --id "$id" --query "Distribution.Status" --output text 2>/dev/null || echo "GONE")
    ENABLED=$(aws cloudfront get-distribution --id "$id" --query "Distribution.DistributionConfig.Enabled" --output text 2>/dev/null || echo "False")
    if [ "$STATUS" = "Deployed" ] && [ "$ENABLED" = "False" ]; then
      break
    fi
    sleep 10
  done
  ETAG=$(aws cloudfront get-distribution-config --id "$id" --query "ETag" --output text)
  aws cloudfront delete-distribution --id "$id" --if-match "$ETAG"
  rm -rf "$TMP"
done

# 2) 删除 OAC（必须先删引用它的分配）
OAC_IDS=$(aws cloudfront list-origin-access-controls \
  --query "OriginAccessControlList.Items[?Name=='${OAC_NAME}'].Id" --output text 2>/dev/null || true)
for oid in $OAC_IDS; do
  if [ -n "$oid" ] && [ "$oid" != "None" ]; then
    ETAG=$(aws cloudfront get-origin-access-control --id "$oid" --query "ETag" --output text)
    aws cloudfront delete-origin-access-control --id "$oid" --if-match "$ETAG"
  fi
done

# 3) 清空并删除三个桶
for B in "$STATIC_BUCKET" "$JPG_BUCKET" "$PDF_BUCKET"; do
  if aws s3api head-bucket --bucket "$B" >/dev/null 2>&1; then
    aws s3 rm "s3://${B}" --recursive --region "$REGION" >/dev/null 2>&1 || true
    aws s3api delete-bucket --bucket "$B" --region "$REGION" 2>/dev/null || true
  fi
done

# 4) 只读复核（无输出即通过）
aws cloudfront list-distributions --query "DistributionList.Items[?Comment=='${COMMENT}'].Id" --output text
aws cloudfront list-origin-access-controls --query "OriginAccessControlList.Items[?Name=='${OAC_NAME}'].Id" --output text
aws s3api list-buckets --query "Buckets[?starts_with(Name,'demo-static-site-')||starts_with(Name,'demo-jpg-')||starts_with(Name,'demo-pdf-')].Name" --output text
echo "cleanup done (no output above means no residue)"
