#!/usr/bin/env python3
# 顶云AWS爱好者 - 为 GlobalOrdersLab 添加新加坡副本（ap-southeast-1）
# 用法：python3 add_replica.py
# 说明：对应 109 实操课控制台「全局表 -> 创建副本」的等价 boto3 步骤；会轮询副本状态直到 ACTIVE。
import time
import sys

import boto3
from botocore.exceptions import ClientError

TABLE = "GlobalOrdersLab"
SOURCE_REGION = "ap-northeast-1"
REPLICA_REGION = "ap-southeast-1"
TIMEOUT_SEC = 900
POLL_SEC = 15


def replica_exists(source_client, region_name):
    try:
        table = source_client.describe_table(TableName=TABLE)["Table"]
    except ClientError as exc:
        if exc.response.get("Error", {}).get("Code") == "ResourceNotFoundException":
            return False
        raise
    return any(r.get("RegionName") == region_name for r in table.get("Replicas", []))


def replica_is_active(source_client, region_name):
    table = source_client.describe_table(TableName=TABLE)["Table"]
    for replica in table.get("Replicas", []):
        if replica.get("RegionName") == region_name and replica.get("ReplicaStatus") == "ACTIVE":
            return True
    return False


def main():
    source = boto3.client("dynamodb", region_name=SOURCE_REGION)

    if replica_exists(source, REPLICA_REGION):
        print(f"副本 {REPLICA_REGION} 已存在，跳过创建。")
    else:
        print(f"为 {TABLE} 创建副本 {REPLICA_REGION} ...")
        source.update_table(
            TableName=TABLE,
            ReplicaUpdates=[{"Create": {"RegionName": REPLICA_REGION}}],
        )

    deadline = time.time() + TIMEOUT_SEC
    while time.time() < deadline:
        if replica_is_active(source, REPLICA_REGION):
            print(f"副本 {REPLICA_REGION} 状态：ACTIVE。")
            return 0
        print(f"等待副本 {REPLICA_REGION} 变为 ACTIVE ...")
        time.sleep(POLL_SEC)

    print(f"超时：副本 {REPLICA_REGION} 在 {TIMEOUT_SEC} 秒内未变为 ACTIVE，请到控制台「全局表」页查看状态。", file=sys.stderr)
    return 1


if __name__ == "__main__":
    sys.exit(main())
