import json


def lambda_handler(event, context):
    # 版本 1：发布第一个版本前把消息改成本行并部署
    return {
        'statusCode': 200,
        'body': json.dumps('Executed our first version')
    }
