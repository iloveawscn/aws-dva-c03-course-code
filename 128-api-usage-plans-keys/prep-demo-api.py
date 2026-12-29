#!/usr/bin/env python3
"""128 录前幂等预置（off-camera preflight）：创建/重置演示 API 与 Lambda。

用法：python3 prep-demo-api.py
依赖：boto3；AWS 凭证使用演示账号的默认链；区域 ap-northeast-1。
说明：仅做录制前准备；演示 API 只有 prod 阶段，方法未开启 API 密钥必需，留给画面内设置。
"""
import io
import json
import pathlib
import time
import zipfile

import boto3

REGION = "ap-northeast-1"
API_NAME = "usage-demo-api"
RESOURCE_PATH = "hello"
STAGE = "prod"
FUNCTION_NAME = "usage-demo-function"
ROLE_NAME = "usage-demo-function-role"
HANDLER = "lambda_function.lambda_handler"
RUNTIME = "python3.13"
TAG = {"HolRecording": "batch7-128"}


def ensure_role(iam):
    try:
        return iam.get_role(RoleName=ROLE_NAME)["Role"]
    except iam.exceptions.NoSuchEntityException:
        trust = {
            "Version": "2012-10-17",
            "Statement": [
                {
                    "Effect": "Allow",
                    "Principal": {"Service": "lambda.amazonaws.com"},
                    "Action": "sts:AssumeRole",
                }
            ],
        }
        role = iam.create_role(
            RoleName=ROLE_NAME,
            AssumeRolePolicyDocument=json.dumps(trust),
            Tags=[{"Key": k, "Value": v} for k, v in TAG.items()],
        )["Role"]
        iam.attach_role_policy(
            RoleName=ROLE_NAME,
            PolicyArn="arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole",
        )
        time.sleep(8)
        return role


def ensure_function(aws_lambda, role):
    source = (pathlib.Path(__file__).parent / "usage-demo-function.py").read_text(encoding="utf-8")
    buf = io.BytesIO()
    with zipfile.ZipFile(buf, "w", zipfile.ZIP_DEFLATED) as zf:
        zf.writestr("lambda_function.py", source)
    zip_bytes = buf.getvalue()
    try:
        aws_lambda.get_function(FunctionName=FUNCTION_NAME)
        aws_lambda.update_function_code(FunctionName=FUNCTION_NAME, ZipFile=zip_bytes)
    except aws_lambda.exceptions.ResourceNotFoundException:
        aws_lambda.create_function(
            FunctionName=FUNCTION_NAME,
            Runtime=RUNTIME,
            Role=role["Arn"],
            Handler=HANDLER,
            Code={"ZipFile": zip_bytes},
            Timeout=5,
            MemorySize=128,
            Tags=TAG,
        )
    aws_lambda.get_waiter("function_active_v2").wait(FunctionName=FUNCTION_NAME)
    return aws_lambda.get_function(FunctionName=FUNCTION_NAME)["Configuration"]["FunctionArn"]


def recreate_api(apigw, aws_lambda, account, function_arn):
    for item in apigw.get_rest_apis()["items"]:
        if item["name"] == API_NAME:
            apigw.delete_rest_api(restApiId=item["id"])
    api = apigw.create_rest_api(
        name=API_NAME,
        endpointConfiguration={"types": ["REGIONAL"]},
        tags=TAG,
    )
    api_id = api["id"]
    root_id = apigw.get_resources(restApiId=api_id)["items"][0]["id"]
    resource = apigw.create_resource(restApiId=api_id, parentId=root_id, pathPart=RESOURCE_PATH)
    resource_id = resource["id"]
    apigw.put_method(
        restApiId=api_id,
        resourceId=resource_id,
        httpMethod="GET",
        authorizationType="NONE",
        apiKeyRequired=False,
    )
    invoke_arn = (
        f"arn:aws:apigateway:{REGION}:lambda:path/2015-03-31/functions/{function_arn}/invocations"
    )
    apigw.put_integration(
        restApiId=api_id,
        resourceId=resource_id,
        httpMethod="GET",
        type="AWS_PROXY",
        integrationHttpMethod="POST",
        uri=invoke_arn,
    )
    try:
        aws_lambda.add_permission(
            FunctionName=FUNCTION_NAME,
            StatementId="apigw-invoke-usage-demo-128",
            Action="lambda:InvokeFunction",
            Principal="apigateway.amazonaws.com",
            SourceArn=f"arn:aws:execute-api:{REGION}:{account}:{api_id}/*/GET/{RESOURCE_PATH}",
        )
    except aws_lambda.exceptions.ResourceConflictException:
        pass
    apigw.create_deployment(restApiId=api_id, stageName=STAGE, description="128 demo")
    time.sleep(3)
    return api_id


def main():
    account = boto3.client("sts").get_caller_identity()["Account"]
    iam = boto3.client("iam")
    aws_lambda = boto3.client("lambda", region_name=REGION)
    apigw = boto3.client("apigateway", region_name=REGION)
    role = ensure_role(iam)
    function_arn = ensure_function(aws_lambda, role)
    api_id = recreate_api(apigw, aws_lambda, account, function_arn)
    print(
        json.dumps(
            {
                "api_id": api_id,
                "stage": STAGE,
                "invoke_url": f"https://{api_id}.execute-api.{REGION}.amazonaws.com/{STAGE}/{RESOURCE_PATH}",
            },
            ensure_ascii=False,
        )
    )


if __name__ == "__main__":
    main()
