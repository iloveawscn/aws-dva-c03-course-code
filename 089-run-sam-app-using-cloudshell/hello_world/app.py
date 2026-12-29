import json


def lambda_handler(event, context):
    # sam init hello-world 模板生成的处理函数（与课程演示一致）
    return {
        "statusCode": 200,
        "body": json.dumps({"message": "hello world"}),
    }
