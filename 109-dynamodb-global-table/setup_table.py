#!/usr/bin/env python3
# 顶云AWS爱好者 - GlobalOrdersLab 一键预备脚本（东京区，按需 + 流新旧映像 + 3 条预置订单）
# 用法：python3 setup_table.py [--region ap-northeast-1]
# 说明：对应 109 实操课的幕后准备步骤；可重复执行（表存在则跳过创建，有数据则跳过灌数）。
import argparse
import json
import os
import sys

import boto3
from botocore.exceptions import ClientError

TABLE = "GlobalOrdersLab"
DEFAULT_REGION = "ap-northeast-1"
ITEMS_FILE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "global-orders-items.json")


def main():
    parser = argparse.ArgumentParser(description="预备 GlobalOrdersLab 演示表与 3 条预置订单")
    parser.add_argument("--region", default=DEFAULT_REGION)
    args = parser.parse_args()

    ddb = boto3.resource("dynamodb", region_name=args.region)
    client = boto3.client("dynamodb", region_name=args.region)

    try:
        table = ddb.Table(TABLE)
        table.load()
        print(f"表已存在（状态：{table.table_status}），跳过创建。")
    except ClientError as exc:
        if exc.response.get("Error", {}).get("Code") != "ResourceNotFoundException":
            raise
        print(f"创建表 {TABLE}（按需模式，开启流 NEW_AND_OLD_IMAGES）...")
        ddb.create_table(
            TableName=TABLE,
            KeySchema=[{"AttributeName": "order_id", "KeyType": "HASH"}],
            AttributeDefinitions=[{"AttributeName": "order_id", "AttributeType": "S"}],
            BillingMode="PAY_PER_REQUEST",
            StreamSpecification={"StreamEnabled": True, "StreamViewType": "NEW_AND_OLD_IMAGES"},
        )
        client.get_waiter("table_exists").wait(TableName=TABLE)
        print("表已就绪（状态：ACTIVE）。")

    count = client.scan(TableName=TABLE, Select="COUNT")["Count"]
    if count > 0:
        print(f"表中已有 {count} 条数据，跳过灌数。")
    else:
        with open(ITEMS_FILE, encoding="utf-8") as fh:
            request_items = json.load(fh)
        resp = client.batch_write_item(RequestItems=request_items)
        unprocessed = resp.get("UnprocessedItems", {})
        print(f"已写入 3 条预置订单，UnprocessedItems：{unprocessed}")
        if unprocessed:
            print("存在未处理项，请重新执行本脚本。", file=sys.stderr)
            return 1

    final = client.scan(TableName=TABLE, Select="COUNT")["Count"]
    print(f"复核：{TABLE} 当前共 {final} 条订单。")
    return 0


if __name__ == "__main__":
    sys.exit(main())
