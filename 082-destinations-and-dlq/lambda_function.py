import json


def lambda_handler(event, context):
    # 目标/死信队列演示：Success=true 正常返回，否则主动抛异常模拟失败执行
    success_flag = event.get("Success")
    if success_flag is True:
        print("Success")
        return {
            "statusCode": 200,
            "body": "Function succeeded"
        }
    print("Failure")
    raise Exception("Failure from event, Success = false, I am failing!")
