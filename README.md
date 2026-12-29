# AWS 开发者实操课程配套代码

品牌：**顶云AWS爱好者**。本仓库收录全部 **58 讲动手实操课**的配套源码、模板、CLI 命令清单与环境清理脚本；所有示例均已脱敏并使用占位符，不包含真实账号 ID、访问密钥、Cookie 或个人信息。

## 使用方式

1. 按课号进入 `<三位课号>-<英文 slug>/`，优先阅读该目录下的 `README.md` 了解实验目标、区域（默认以东京 `ap-northeast-1` 为例）、前置条件与成本说明。
2. 从脚本或模板文件复制命令到 AWS 控制台或 CloudShell 执行；遇到 `<YOUR_...>` 等占位符时替换为自己的演示参数。
3. 实验完成后务必按各目录提供的 `cleanup.sh` / `cleanup.py` 或清理步骤删除云上资源，避免产生额外费用。
4. 根目录 `code-manifest.json` 为全量 58 讲结构化索引。

## 58 讲实操索引

| 课号 | 课时主题 | 目录 | 主要内容 |
|---:|---|---|---|
| 003 | 免费额度与沙盒环境 | `003-free-tier-vs-sandbox/` | 月度预算 JSON 模板与 AWS CLI 预算创建/核查/清理命令。 |
| 011 | 配置多因素认证 MFA | `011-setup-mfa/` | MFA 设备类型对比说明与 CLI 清理参考命令。 |
| 016 | 安装 AWS CLI | `016-aws-cli/` | Amazon Linux 2023 / Ubuntu 安装 AWS CLI、版本校验与实例清理脚本。 |
| 017 | 配置 AWS CLI 凭证 | `017-aws-cli-credentials/` | aws configure 配置命令、脱敏凭证模板与演示密钥/实例清理脚本。 |
| 018 | AWS CLI 使用概览 | `018-aws-cli-overview/` | AWS CLI 高频命令清单、S3 验证文件与清理脚本。 |
| 019 | CLI 承担 IAM 角色 | `019-cli-iam-role/` | IAM Role 信任策略模板、CLI Profile 配置与清理脚本。 |
| 024 | 创建自定义 VPC | `024-create-custom-vpc/` | 「仅 VPC」手动建网参数清单（零 NAT 网关）与复现清理说明。 |
| 026 | 创建并挂载 EBS 卷 | `026-ebs/` | EBS 创建/挂载/快照/跨区复制命令与清理脚本。 |
| 028 | 创建 EFS 文件系统 | `028-efs/` | EFS 跨可用区挂载脚本与清理脚本。 |
| 030 | 使用 User Data 与 Metadata | `030-user-data-metadata/` | EC2 User Data 引导脚本、IMDSv2 实例元数据查询命令与清理脚本。 |
| 032 | 访问密钥与 IAM 角色练习 | `032-access-keys-and-iam-roles/` | EC2 实例内访问密钥 vs IAM 角色对比命令、信任策略模板与清理脚本。 |
| 037 | 创建扩展策略 | `037-scaling-policy/` | ALB + ASG 扩缩容压力测试脚本与清理脚本。 |
| 038 | CLI 创建 ASG 与 ALB | `038-cli-asg-and-alb/` | AWS CLI 创建启动模板/ASG/ALB 命令清单与 IMDSv2 user-data.sh。 |
| 047 | 配置复制与生命周期规则 | `047-s3-replication-and-lifecycle/` | S3 跨区域复制（东京→新加坡）信任/权限策略模板、生命周期规则与全版本清理脚本。 |
| 050 | 使用 KMS 强制加密 | `050-s3-enforce-kms-encryption/` | S3 KMS 强制加密桶策略模板及应用/验证/清理脚本。 |
| 051 | S3 事件通知 | `051-s3-event-notifications/` | S3 事件通知（S3 → SNS → SQS 扇出）访问策略模板与清理脚本。 |
| 058 | CloudFront 缓存与行为设置 | `058-cloudfront/` | CloudFront 静态网站示例页与多媒体素材、桶策略/OAC 模板及清理脚本。 |
| 063 | 创建与更新堆栈 | `063-cfn-create-and-update-stacks/` | CloudFormation 跨区域通用模板（SSM 动态获取 AL2023 AMI + t3.micro）、变更集示例与清理脚本。 |
| 064 | CLI 创建嵌套堆栈 | `064-cli-nested-stack/` | CloudFormation 嵌套堆栈模板（VPC + 双子网 + 父模板）与 CLI 部署命令。 |
| 066 | 复杂 VPC 堆栈 | `066-complex-vpc-stack/` | 复杂 VPC CloudFormation 模板与 CLI 部署/清理命令。 |
| 075 | 调用函数 | `075-invoking-functions/` | Lambda 同步/无载荷/异步三种调用 CLI 命令、测试载荷与清理脚本。 |
| 076 | 创建事件源映射 | `076-lambda-event-source-mapping/` | SQS → Lambda 事件源映射 Python 3.13 示例函数与 CLI 命令清单。 |
| 078 | 使用版本与别名 | `078-using-versions-and-aliases/` | Lambda 版本与别名（50/50 权重分流）三版函数代码、调用与清理脚本。 |
| 080 | 使用环境变量 | `080-using-environment-variables/` | Lambda 明文/KMS 加密环境变量两版代码、配置清单与清理脚本。 |
| 082 | Destinations 与 DLQ | `082-destinations-and-dlq/` | Lambda Destinations 与 SQS DLQ 示例函数、成功/失败载荷与清理脚本。 |
| 089 | CloudShell 运行 SAM 应用 | `089-run-sam-app-using-cloudshell/` | AWS SAM 应用模板、Lambda 处理器与 CloudShell 构建部署/清理脚本。 |
| 090 | 无服务器应用仓库 | `090-serverless-application-repository/` | SAR 公开示例应用测试文件与删栈/删桶清理脚本。 |
| 095 | 创建 DynamoDB 表练习 | `095-create-dynamodb-tables/` | DynamoDB Orders 演示表结构与测试数据集。 |
| 100 | Scan API 查询 | `100-dynamodb-scan-api/` | DynamoDB Scan API（分页、投影、过滤、并行扫描）命令与灌数脚本。 |
| 101 | Query API 查询 | `101-dynamodb-query-api/` | DynamoDB Query API（含保留字转义）命令与灌数脚本。 |
| 103 | 创建 LSI 与 GSI | `103-dynamodb-lsi-gsi/` | DynamoDB LSI 与 GSI 索引设计（OrdersIndexLab）及查询清理脚本。 |
| 105 | 为项目添加 TTL | `105-dynamodb-ttl/` | DynamoDB TTL 测试数据生成与查询清理脚本。 |
| 109 | 启用 Global Table | `109-dynamodb-global-table/` | DynamoDB Global Table（东京↔新加坡）建表、加副本与逆序清理脚本。 |
| 113 | SQS 队列操作 | `113-sqs-queues/` | SQS 标准队列/FIFO 队列/DLQ 操作 CLI 命令与清理脚本。 |
| 116 | 简单无服务器应用 | `116-simple-serverless-app/` | SNS → SQS → Lambda → CloudWatch Logs 无服务器扇出示例与清理脚本。 |
| 118 | 创建状态机 | `118-step-functions/` | Step Functions 最小 ASL 状态机定义、测试输入与清理脚本。 |
| 120 | 创建事件总线与规则 | `120-eventbridge/` | EventBridge 自定义事件总线与规则模式、测试事件及清理脚本。 |
| 124 | Lambda 代理集成构建 API | `124-lambda-api/` | API Gateway Lambda 代理集成 Python 3.13 示例函数、curl 测试与清理脚本。 |
| 126 | 配置缓存与限流 | `126-api-caching-throttling/` | API Gateway 阶段缓存与限流验证脚本、演示函数及清理脚本。 |
| 128 | 使用计划与 API 密钥 | `128-api-usage-plans-keys/` | API Gateway 使用计划与 API 密钥验证脚本、参数样例及清理脚本。 |
| 129 | API+Lambda+DynamoDB 微服务 | `129-api-lambda-dynamodb/` | API Gateway + Lambda + DynamoDB 微服务（最小权限 IAM + 测试事件）与清理脚本。 |
| 139 | EC2 启动类型创建 ECS 集群 | `139-ecs-ec2-cluster/` | EC2 启动类型创建 ECS 集群参数清单与清理脚本。 |
| 140 | ALB 启动任务与服务 | `140-alb-task-and-service/` | ECS ALB 启动任务与服务定义 JSON 及 CLI 命令清单。 |
| 142 | Fargate 蓝绿 CI-CD 流水线（一） | `142-fargate-cicd-part1/` | Fargate 蓝绿 CI/CD（一）：ECR 仓库、构建机与 v1 镜像推送素材。 |
| 143 | Fargate 蓝绿 CI-CD 流水线（二） | `143-fargate-cicd-part2/` | Fargate 蓝绿 CI/CD（二）：任务定义、双目标组与双监听器 ALB 配置素材。 |
| 144 | Fargate 蓝绿 CI-CD 流水线（三） | `144-fargate-cicd-part3/` | Fargate 蓝绿 CI/CD（三）：Fargate 集群与 CODE_DEPLOY 服务模板。 |
| 146 | AWS Copilot | `146-aws-copilot/` | AWS Copilot Dockerfile、示例网页、manifest.yml 与 CLI 命令清单。 |
| 150 | Git 与 GitHub | `150-git-and-github/` | Git 基础命令速查与 GitHub 仓库协作示例脚本。 |
| 152 | 创建流水线与应用 | `152-create-pipeline-and-app/` | CodePipeline 静态网站流水线示例网页与命令清单。 |
| 154 | 添加构建阶段 | `154-add-build-stage/` | CodeBuild buildspec.yml、v2 页面与流水线构建/清理命令。 |
| 156 | Fargate 蓝绿 CI-CD 流水线（四） | `156-fargate-cicd-part4/` | Fargate 蓝绿 CI/CD（四）：CodeDeploy 与 CodePipeline 首次蓝绿部署配置。 |
| 157 | Fargate 蓝绿 CI-CD 流水线（五） | `157-fargate-cicd-part5/` | Fargate 蓝绿 CI/CD（五）：v2 发布切换与全套资源逆序清理脚本。 |
| 163 | 创建 RDS 数据库 | `163-create-rds-database/` | Amazon RDS 数据库 CLI 建库参考、参数说明与清理脚本。 |
| 167 | 创建 RDS 加密副本 | `167-rds-encrypted-copy/` | Amazon RDS 快照加密复制与清理脚本。 |
| 180 | 查看 CloudWatch Logs | `180-review-cloudwatch-logs/` | CloudWatch Logs 演示日志组初始化脚本与 Logs Insights 查询语句。 |
| 183 | 创建 CloudTrail 跟踪 | `183-create-cloudtrail-trail/` | CloudTrail 演示跟踪参数清单与清理脚本。 |
| 185 | 创建自定义 KMS 密钥 | `185-create-custom-kms-keys/` | KMS 自定义密钥策略脱敏模板、参数清单与清理脚本。 |
| 191 | 密钥管理 | `191-working-with-secrets/` | Secrets Manager CLI 演示命令、占位测试密钥 JSON 与强制清理脚本。 |
