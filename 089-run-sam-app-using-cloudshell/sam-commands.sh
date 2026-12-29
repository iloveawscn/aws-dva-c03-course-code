#!/usr/bin/env bash
# 089 CloudShell 运行 SAM 应用：init → build → deploy --guided → curl 验证
set -euo pipefail

# 0) 环境确认：CloudShell 与函数/栈同区
aws configure get region
python --version
sam --version

# 1) 生成 hello-world 应用（运行时按 python --version 实际输出对齐受支持版本）
sam init --runtime python3.13 --dependency-manager pip --app-template hello-world --name sam-app

# 2) 查看生成结构
cd sam-app
ls
cat template.yaml

# 3) 构建
sam build

# 4) 交互式部署（问答要点：栈名 sam-app 回车；区域回车接受默认；
#    confirm changes Y；Allow SAM CLI IAM role creation Y；preserve state N；
#    no authentication Y；save arguments Y；samconfig.toml 回车；default 回车）
sam deploy --guided

# 5) 从输出取 API 端点并验证（也可用 CloudFormation 控制台「输出」页签复制）
API_URL=$(aws cloudformation describe-stacks --stack-name sam-app \
  --output text --query "Stacks[0].Outputs[?OutputKey=='HelloWorldApi'].OutputValue")
echo "API_URL=$API_URL"
curl "$API_URL"
echo
# 预期返回：{"message": "hello world"}
