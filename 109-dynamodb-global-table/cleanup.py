#!/usr/bin/env python3
# 顶云AWS爱好者 - GlobalOrdersLab 清理脚本
# 用法：python3 cleanup.py
# 顺序：先删除新加坡副本并等待副本从列表消失 -> 删除东京主表 -> 东京/新加坡双区只读验空
import time
import sys

import boto3
from botocore.exceptions import ClientError

TABLE = "GlobalOrdersLab"
SOURCE_REGION = "ap-northeast-1"
REPLICA_REGION = "ap-southeast-1"
TIMEOUT_SEC = 900
POLL_SEC = 15


def list_replicas(source_client):
    try:
        table = source_client.describe_table(TableName=TABLE)["Table"]
    except ClientError as exc:
        if exc.response.get("Error", {}).get("Code") == "ResourceNotFoundException":
            return None
        raise
    return table.get("Replicas", [])


def main():
    source = boto3.client("dynamodb", region_name=SOURCE_REGION)

    replicas = list_replicas(source)
    if replicas is None:
        print(f"东京区未找到 {TABLE}，跳过删表步骤。")
    else:
        has_replica = any(r.get("RegionName") == REPLICA_REGION for r in replicas)
        if has_replica:
            print(f"删除副本 {REPLICA_REGION} ...")
            source.update_table(
                TableName=TABLE,
                ReplicaUpdates=[{"Delete": {"RegionName": REPLICA_REGION}}],
            )
            deadline = time.time() + TIMEOUT_SEC
            while time.time() < deadline:
                remaining = list_replicas(source) or []
                if not any(r.get("RegionName") == REPLICA_REGION for r in remaining):
                    print(f"副本 {REPLICA_REGION} 已删除。")
                    break
                time.sleep(POLL_SEC)
            else:
                print(f"超时：副本 {REPLICA_REGION} 未在 {TIMEOUT_SEC} 秒内删除完成，请到控制台确认。", file=sys.stderr)
                return 1
        else:
            print(f"未发现副本 {REPLICA_REGION}，跳过删副本。")

        print(f"删除主表 {TABLE} ...")
        source.delete_table(TableName=TABLE)
        source.get_waiter("table_not_exists").wait(TableName=TABLE, WaiterConfig={"Delay": 15, "MaxAttempts": 40})
        print(f"主表 {TABLE} 已删除。")

    all_clean = True
    for region_name in (SOURCE_REGION, REPLICA_REGION):
        client = boto3.client("dynamodb", region_name=region_name)
        names = client.list_tables().get("TableNames", [])
        present = TABLE in names
        print(f"只读验空 {region_name}：{TABLE} 存在 = {present}")
        if present:
            all_clean = False
    return 0 if all_clean else 1


if __name__ == "__main__":
    sys.exit(main())
