# AWS DVA-C03 开发者认证课：配套实操源码

品牌：**顶云AWS爱好者**。本仓库收录《AWS DVA-C03 开发者认证课：系统学习+实战》全部 **58 讲动手实操课**的配套源码、策略模板、CLI 命令清单与环境清理脚本。所有示例均已脱敏并使用占位符，不含任何真实 AWS 账号 ID、访问密钥或个人信息。

## 快速使用指南

1. **如何快速找到本讲代码**：
   - 最快方式：在课程实操视频下方直接点击「本讲配套源码」链接，直达对应目录；
   - 仓库内查找：按下方**课程章节分组**浏览，或使用浏览器 `Ctrl+F`（Mac `Cmd+F`）搜索**中文课时名**或**三位课号**，点击目录名即可进入。
2. **克隆到 AWS CloudShell 或本地**：
   ```bash
   git clone https://github.com/iloveawscn/aws-dva-c03-course-code.git
   cd aws-dva-c03-course-code
   ```
3. **实操与清理提醒**：
   - 进入 `<课号>-<slug>/` 后优先阅读目录内的 `README.md`，默认演示区域为东京区（`ap-northeast-1`）；遇到 `<YOUR_...>` 占位符请替换为自己的演示参数。
   - 每次实验完成后，务必按各目录提供的 `cleanup.sh` / 清理步骤删除云上资源，避免产生额外费用。

## 按课程章节索引（共 58 讲实操源码）

### 第 1 章：开始课程（1 讲）

| 课号 | 课程中文课时名 | 代码目录（点击直达） | 主要内容 |
|---:|---|---|---|
| 003 | 实操：免费额度与沙盒环境 | [`003-free-tier-vs-sandbox/`](./003-free-tier-vs-sandbox/) | 月度预算 JSON 模板与 AWS CLI 预算创建/核查/清理命令。 |

### 第 2 章：账户与 IAM（1 讲）

| 课号 | 课程中文课时名 | 代码目录（点击直达） | 主要内容 |
|---:|---|---|---|
| 011 | 实操：配置多因素认证 MFA | [`011-setup-mfa/`](./011-setup-mfa/) | MFA 设备类型对比说明与 CLI 清理参考命令。 |

### 第 3 章：AWS CLI 命令行（4 讲）

| 课号 | 课程中文课时名 | 代码目录（点击直达） | 主要内容 |
|---:|---|---|---|
| 016 | 实操：安装 AWS CLI | [`016-aws-cli/`](./016-aws-cli/) | Amazon Linux 2023 / Ubuntu 安装 AWS CLI、版本校验与实例清理脚本。 |
| 017 | 实操：配置 AWS CLI 凭证 | [`017-aws-cli-credentials/`](./017-aws-cli-credentials/) | aws configure 配置命令、脱敏凭证模板与演示密钥/实例清理脚本。 |
| 018 | 实操：AWS CLI 使用概览 | [`018-aws-cli-overview/`](./018-aws-cli-overview/) | AWS CLI 高频命令清单、S3 验证文件与清理脚本。 |
| 019 | 实操：CLI 承担 IAM 角色 | [`019-cli-iam-role/`](./019-cli-iam-role/) | IAM Role 信任策略模板、CLI Profile 配置与清理脚本。 |

### 第 4 章：Amazon VPC、EC2 与 ELB（7 讲）

| 课号 | 课程中文课时名 | 代码目录（点击直达） | 主要内容 |
|---:|---|---|---|
| 024 | 实操：创建自定义 VPC | [`024-create-custom-vpc/`](./024-create-custom-vpc/) | 「仅 VPC」手动建网参数清单（零 NAT 网关）与复现清理说明。 |
| 026 | 实操：创建并挂载 EBS 卷 | [`026-ebs/`](./026-ebs/) | EBS 创建/挂载/快照/跨区复制命令与清理脚本。 |
| 028 | 实操：创建 EFS 文件系统 | [`028-efs/`](./028-efs/) | EFS 跨可用区挂载脚本与清理脚本。 |
| 030 | 实操：使用 User Data 与 Metadata | [`030-user-data-metadata/`](./030-user-data-metadata/) | EC2 User Data 引导脚本、IMDSv2 实例元数据查询命令与清理脚本。 |
| 032 | 实操：访问密钥与 IAM 角色练习 | [`032-access-keys-and-iam-roles/`](./032-access-keys-and-iam-roles/) | EC2 实例内访问密钥 vs IAM 角色对比命令、信任策略模板与清理脚本。 |
| 037 | 实操：创建扩展策略 | [`037-scaling-policy/`](./037-scaling-policy/) | ALB + ASG 扩缩容压力测试脚本与清理脚本。 |
| 038 | 实操：CLI 创建 ASG 与 ALB | [`038-cli-asg-and-alb/`](./038-cli-asg-and-alb/) | AWS CLI 创建启动模板/ASG/ALB 命令清单与 IMDSv2 user-data.sh。 |

### 第 5 章：Amazon S3 与 CloudFront（4 讲）

| 课号 | 课程中文课时名 | 代码目录（点击直达） | 主要内容 |
|---:|---|---|---|
| 047 | 实操：配置复制与生命周期规则 | [`047-s3-replication-and-lifecycle/`](./047-s3-replication-and-lifecycle/) | S3 跨区域复制（东京→新加坡）信任/权限策略模板、生命周期规则与全版本清理脚本。 |
| 050 | 实操：使用 KMS 强制加密 | [`050-s3-enforce-kms-encryption/`](./050-s3-enforce-kms-encryption/) | S3 KMS 强制加密桶策略模板及应用/验证/清理脚本。 |
| 051 | 实操：S3 事件通知 | [`051-s3-event-notifications/`](./051-s3-event-notifications/) | S3 事件通知（S3 → SNS → SQS 扇出）访问策略模板与清理脚本。 |
| 058 | 实操：CloudFront 缓存与行为设置 | [`058-cloudfront/`](./058-cloudfront/) | CloudFront 静态网站示例页与多媒体素材、桶策略/OAC 模板及清理脚本。 |

### 第 6 章：基础设施即代码与 PaaS（3 讲）

| 课号 | 课程中文课时名 | 代码目录（点击直达） | 主要内容 |
|---:|---|---|---|
| 063 | 实操：创建与更新堆栈 | [`063-cfn-create-and-update-stacks/`](./063-cfn-create-and-update-stacks/) | CloudFormation 跨区域通用模板（SSM 动态获取 AL2023 AMI + t3.micro）、变更集示例与清理脚本。 |
| 064 | 实操：CLI 创建嵌套堆栈 | [`064-cli-nested-stack/`](./064-cli-nested-stack/) | CloudFormation 嵌套堆栈模板（VPC + 双子网 + 父模板）与 CLI 部署命令。 |
| 066 | 实操：复杂 VPC 堆栈 | [`066-complex-vpc-stack/`](./066-complex-vpc-stack/) | 复杂 VPC CloudFormation 模板与 CLI 部署/清理命令。 |

### 第 7 章：AWS Lambda 与 AWS SAM（7 讲）

| 课号 | 课程中文课时名 | 代码目录（点击直达） | 主要内容 |
|---:|---|---|---|
| 075 | 实操：调用函数 | [`075-invoking-functions/`](./075-invoking-functions/) | Lambda 同步/无载荷/异步三种调用 CLI 命令、测试载荷与清理脚本。 |
| 076 | 实操：创建事件源映射 | [`076-lambda-event-source-mapping/`](./076-lambda-event-source-mapping/) | SQS → Lambda 事件源映射 Python 3.13 示例函数与 CLI 命令清单。 |
| 078 | 实操：使用版本与别名 | [`078-using-versions-and-aliases/`](./078-using-versions-and-aliases/) | Lambda 版本与别名（50/50 权重分流）三版函数代码、调用与清理脚本。 |
| 080 | 实操：使用环境变量 | [`080-using-environment-variables/`](./080-using-environment-variables/) | Lambda 明文/KMS 加密环境变量两版代码、配置清单与清理脚本。 |
| 082 | 实操：Destinations 与 DLQ | [`082-destinations-and-dlq/`](./082-destinations-and-dlq/) | Lambda Destinations 与 SQS DLQ 示例函数、成功/失败载荷与清理脚本。 |
| 089 | 实操：CloudShell 运行 SAM 应用 | [`089-run-sam-app-using-cloudshell/`](./089-run-sam-app-using-cloudshell/) | AWS SAM 应用模板、Lambda 处理器与 CloudShell 构建部署/清理脚本。 |
| 090 | 实操：无服务器应用仓库 | [`090-serverless-application-repository/`](./090-serverless-application-repository/) | SAR 公开示例应用测试文件与删栈/删桶清理脚本。 |

### 第 8 章：Amazon DynamoDB（6 讲）

| 课号 | 课程中文课时名 | 代码目录（点击直达） | 主要内容 |
|---:|---|---|---|
| 095 | 实操：创建 DynamoDB 表练习 | [`095-create-dynamodb-tables/`](./095-create-dynamodb-tables/) | DynamoDB Orders 演示表结构与测试数据集。 |
| 100 | 实操：Scan API 查询 | [`100-dynamodb-scan-api/`](./100-dynamodb-scan-api/) | DynamoDB Scan API（分页、投影、过滤、并行扫描）命令与灌数脚本。 |
| 101 | 实操：Query API 查询 | [`101-dynamodb-query-api/`](./101-dynamodb-query-api/) | DynamoDB Query API（含保留字转义）命令与灌数脚本。 |
| 103 | 实操：创建 LSI 与 GSI | [`103-dynamodb-lsi-gsi/`](./103-dynamodb-lsi-gsi/) | DynamoDB LSI 与 GSI 索引设计（OrdersIndexLab）及查询清理脚本。 |
| 105 | 实操：为项目添加 TTL | [`105-dynamodb-ttl/`](./105-dynamodb-ttl/) | DynamoDB TTL 测试数据生成与查询清理脚本。 |
| 109 | 实操：启用 Global Table | [`109-dynamodb-global-table/`](./109-dynamodb-global-table/) | DynamoDB Global Table（东京↔新加坡）建表、加副本与逆序清理脚本。 |

### 第 9 章：应用集成与 API 网关（8 讲）

| 课号 | 课程中文课时名 | 代码目录（点击直达） | 主要内容 |
|---:|---|---|---|
| 113 | 实操：SQS 队列操作 | [`113-sqs-queues/`](./113-sqs-queues/) | SQS 标准队列/FIFO 队列/DLQ 操作 CLI 命令与清理脚本。 |
| 116 | 实操：简单无服务器应用 | [`116-simple-serverless-app/`](./116-simple-serverless-app/) | SNS → SQS → Lambda → CloudWatch Logs 无服务器扇出示例与清理脚本。 |
| 118 | 实操：创建状态机 | [`118-step-functions/`](./118-step-functions/) | Step Functions 最小 ASL 状态机定义、测试输入与清理脚本。 |
| 120 | 实操：创建事件总线与规则 | [`120-eventbridge/`](./120-eventbridge/) | EventBridge 自定义事件总线与规则模式、测试事件及清理脚本。 |
| 124 | 实操：Lambda 代理集成构建 API | [`124-lambda-api/`](./124-lambda-api/) | API Gateway Lambda 代理集成 Python 3.13 示例函数、curl 测试与清理脚本。 |
| 126 | 实操：配置缓存与限流 | [`126-api-caching-throttling/`](./126-api-caching-throttling/) | API Gateway 阶段缓存与限流验证脚本、演示函数及清理脚本。 |
| 128 | 实操：使用计划与 API 密钥 | [`128-api-usage-plans-keys/`](./128-api-usage-plans-keys/) | API Gateway 使用计划与 API 密钥验证脚本、参数样例及清理脚本。 |
| 129 | 实操：API+Lambda+DynamoDB 微服务 | [`129-api-lambda-dynamodb/`](./129-api-lambda-dynamodb/) | API Gateway + Lambda + DynamoDB 微服务（最小权限 IAM + 测试事件）与清理脚本。 |

### 第 10 章：容器服务 ECS / EKS（6 讲）

| 课号 | 课程中文课时名 | 代码目录（点击直达） | 主要内容 |
|---:|---|---|---|
| 139 | 实操：EC2 启动类型创建 ECS 集群 | [`139-ecs-ec2-cluster/`](./139-ecs-ec2-cluster/) | EC2 启动类型创建 ECS 集群参数清单与清理脚本。 |
| 140 | 实操：ALB 启动任务与服务 | [`140-alb-task-and-service/`](./140-alb-task-and-service/) | ECS ALB 启动任务与服务定义 JSON 及 CLI 命令清单。 |
| 142 | 实操：Fargate 蓝绿 CI-CD 流水线（一） | [`142-fargate-cicd-part1/`](./142-fargate-cicd-part1/) | Fargate 蓝绿 CI/CD（一）：ECR 仓库、构建机与 v1 镜像推送素材。 |
| 143 | 实操：Fargate 蓝绿 CI-CD 流水线（二） | [`143-fargate-cicd-part2/`](./143-fargate-cicd-part2/) | Fargate 蓝绿 CI/CD（二）：任务定义、双目标组与双监听器 ALB 配置素材。 |
| 144 | 实操：Fargate 蓝绿 CI-CD 流水线（三） | [`144-fargate-cicd-part3/`](./144-fargate-cicd-part3/) | Fargate 蓝绿 CI/CD（三）：Fargate 集群与 CODE_DEPLOY 服务模板。 |
| 146 | 实操：AWS Copilot | [`146-aws-copilot/`](./146-aws-copilot/) | AWS Copilot Dockerfile、示例网页、manifest.yml 与 CLI 命令清单。 |

### 第 11 章：AWS 开发者工具（CI/CD）（5 讲）

| 课号 | 课程中文课时名 | 代码目录（点击直达） | 主要内容 |
|---:|---|---|---|
| 150 | 实操：Git 与 GitHub | [`150-git-and-github/`](./150-git-and-github/) | Git 基础命令速查与 GitHub 仓库协作示例脚本。 |
| 152 | 实操：创建流水线与应用 | [`152-create-pipeline-and-app/`](./152-create-pipeline-and-app/) | CodePipeline 静态网站流水线示例网页与命令清单。 |
| 154 | 实操：添加构建阶段 | [`154-add-build-stage/`](./154-add-build-stage/) | CodeBuild buildspec.yml、v2 页面与流水线构建/清理命令。 |
| 156 | 实操：Fargate 蓝绿 CI-CD 流水线（四） | [`156-fargate-cicd-part4/`](./156-fargate-cicd-part4/) | Fargate 蓝绿 CI/CD（四）：CodeDeploy 与 CodePipeline 首次蓝绿部署配置。 |
| 157 | 实操：Fargate 蓝绿 CI-CD 流水线（五） | [`157-fargate-cicd-part5/`](./157-fargate-cicd-part5/) | Fargate 蓝绿 CI/CD（五）：v2 发布切换与全套资源逆序清理脚本。 |

### 第 12 章：数据库与数据分析（2 讲）

| 课号 | 课程中文课时名 | 代码目录（点击直达） | 主要内容 |
|---:|---|---|---|
| 163 | 实操：创建 RDS 数据库 | [`163-create-rds-database/`](./163-create-rds-database/) | Amazon RDS 数据库 CLI 建库参考、参数说明与清理脚本。 |
| 167 | 实操：创建 RDS 加密副本 | [`167-rds-encrypted-copy/`](./167-rds-encrypted-copy/) | Amazon RDS 快照加密复制与清理脚本。 |

### 第 13 章：管理、监控与安全（4 讲）

| 课号 | 课程中文课时名 | 代码目录（点击直达） | 主要内容 |
|---:|---|---|---|
| 180 | 实操：查看 CloudWatch Logs | [`180-review-cloudwatch-logs/`](./180-review-cloudwatch-logs/) | CloudWatch Logs 演示日志组初始化脚本与 Logs Insights 查询语句。 |
| 183 | 实操：创建 CloudTrail 跟踪 | [`183-create-cloudtrail-trail/`](./183-create-cloudtrail-trail/) | CloudTrail 演示跟踪参数清单与清理脚本。 |
| 185 | 实操：创建自定义 KMS 密钥 | [`185-create-custom-kms-keys/`](./185-create-custom-kms-keys/) | KMS 自定义密钥策略脱敏模板、参数清单与清理脚本。 |
| 191 | 实操：密钥管理 | [`191-working-with-secrets/`](./191-working-with-secrets/) | Secrets Manager CLI 演示命令、占位测试密钥 JSON 与强制清理脚本。 |
