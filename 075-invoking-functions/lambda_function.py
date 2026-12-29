import json


def lambda_handler(event, context):
    # 打印收到的事件，方便在 CloudWatch 日志里确认每次调用
    print("Received event: " + json.dumps(event))
    return {
        'statusCode': 200,
        'body': json.dumps('Hello from Lambda!')
    }
