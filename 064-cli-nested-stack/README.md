# 064 实操：CLI 创建嵌套堆栈 — 配套文件与说明

本目录是学员可见的配套文件：

- `vpc.yaml`：VPC 子模板（`AWS::EC2::VPC`，CIDR `10.0.0.0/16`，输出 `VpcId`）。
- `subnet-one.yaml` / `subnet-two.yaml`：两个子网子模板（`AWS::EC2::Subnet`，分别位于可用区索引 0 和 1，CIDR `10.0.1.0/24` 与 `10.0.2.0/24`，参数 `VpcId`，各自输出子网 ID）。
- `main.yaml`：顶层模板（三个 `AWS::CloudFormation::Stack` 嵌套资源，`TemplateURL` 用 `<TEMPLATE_BASE_URL>` 占位，`Parameters` 通过 `!GetAtt VPCStack.Outputs.VpcId` 传入 VPC ID）。
- `commands.sh`：CloudShell 全流程命令，包含建桶、上传、渲染顶层模板、`create-stack`、等待、查看子堆栈、`delete-stack`、清空并删除存储桶与只读复核。

## 演示流程

1. 在 CloudShell 中确认 `aws --version` 并把默认区域设为 `ap-northeast-1`。
2. 准备三个子模板 `vpc.yaml`、`subnet-one.yaml`、`subnet-two.yaml`（视频中用单行 `printf` 写入，课后可直接使用本目录文件）。
3. 用时间戳生成全局唯一桶名 `hol-b11-nested-<timestamp>`，创建存储桶并上传三个子模板。
4. 把 `<TEMPLATE_BASE_URL>` 替换为 `https://<bucket>.s3.ap-northeast-1.amazonaws.com`，生成 `main.ready.yaml`。
5. 运行 `aws cloudformation create-stack --stack-name hol-b11-nested-stack --template-body file://main.ready.yaml --capabilities CAPABILITY_NAMED_IAM --region ap-northeast-1`。
6. 等待 `stack-create-complete`，在控制台查看父堆栈与三个嵌套子堆栈及输出，再到 Amazon VPC 控制台核对 VPC 与两个子网。

## 关键点

- 子模板必须存放在与父堆栈同区域的 Amazon S3 存储桶，`TemplateURL` 为 HTTPS 地址；`CAPABILITY_NAMED_IAM` 只在模板包含 IAM 资源时才需要，本示例保留该参数用于演示规范写法。
- `delete-stack` 删除父堆栈时会按依赖逆序删除嵌套子堆栈和子网、VPC，但不会清空或删除 S3 里的模板对象与存储桶。
- 本讲资源统一 `hol-b11-nested-*` 命名与 `10.0.0.0/16` 网段，与 066 的 `hol-b11-vpc-*`（`10.8.0.0/16`）完全隔离。

## 清理

- 删除父堆栈并等待完成：`aws cloudformation delete-stack` + `wait stack-delete-complete`。
- 清空并删除模板桶：`aws s3 rm s3://<bucket> --recursive` + `aws s3 rb s3://<bucket>`。
- 只读复核 VPC 控制台与 CLI 无 `hol-b11-nested-vpc` 与两个子网；受保护基线（默认 VPC、AWS-COURSE VPC）保持不动。
- 费用口径：本讲只创建 CloudFormation 堆栈与 S3 小对象，不创建 NAT 网关、EC2 实例或数据库；实际费用以账户账单为准，录完立即清理。
