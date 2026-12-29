import json
import os


def lambda_handler(event, context):
    # 版本 1：明文读取环境变量（用于演示加密前的问题）
    db_host = os.environ["DB_HOST"]
    db_user = os.environ["DB_USER"]
    db_pass = os.environ["DB_PASS"]
    print("Connected to %s as %s with %s" % (db_host, db_user, db_pass))
    return {
        'statusCode': 200,
        'body': json.dumps('Hello from Lambda!')
    }
