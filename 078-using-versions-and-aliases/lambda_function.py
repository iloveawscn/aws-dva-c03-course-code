import json


def lambda_handler(event, context):
    # 默认版本（$LATEST 初版）：返回默认消息
    return {
        'statusCode': 200,
        'body': json.dumps('Hello from Lambda!')
    }
