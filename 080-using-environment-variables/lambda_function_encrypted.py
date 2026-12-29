import json
import os

import boto3
from base64 import b64decode


def lambda_handler(event, context):
    # 版本 2：DB_PASS 已单独加密，运行时拿到的是密文，用 KMS 解密后再打印
    db_host = os.environ["DB_HOST"]
    db_user = os.environ["DB_USER"]
    encrypted = os.environ["DB_PASS"]

    print("Encrypted DB_PASS: %s" % encrypted)
    decrypted = boto3.client("kms").decrypt(
        CiphertextBlob=b64decode(encrypted),
        EncryptionContext={"LambdaFunctionName": os.environ["AWS_LAMBDA_FUNCTION_NAME"]}
    )["Plaintext"].decode("utf-8")
    print("Decrypted DB_PASS: %s" % decrypted)
    print("Connected to %s as %s with %s" % (db_host, db_user, decrypted))
    return {
        'statusCode': 200,
        'body': json.dumps('Hello from Lambda!')
    }
