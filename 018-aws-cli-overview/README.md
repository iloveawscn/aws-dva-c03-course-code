# 018 AWS CLI 使用概览 — 演示素材、IAM 角色策略与清理脚本

品牌：**顶云AWS爱好者**。本目录对应 `018` 实操课「AWS CLI 使用概览」：在 Amazon Linux 2023 EC2 实例终端里用 AWS CLI 第二版查询帮助、查看 EC2 实例、完成 S3 建桶/上传/列对象/删除桶闭环，并用帮助命令核对 `terminate-instances` 的正确命名。

## 文件清单

- `cli-commands.sh`：实例终端命令清单（帮助 → EC2 查询 → S3 全链路 → 删除桶失败/--force 成功 → terminate-instances 帮助）。
- `sample-upload.txt`：纯文本测试对象（与终端内创建的 `sample-upload.txt` 内容一致）。
- `cleanup.sh`：清空并删除 `hol-demo-cli-s3-` 前缀演示桶，终止 `hol-cli-overview` 实例并等待已终止；只处理固定前缀与演示实例名。
- `README.md`：本说明。

## 预置 IAM 角色（录制前准备，零费用）

实例启动前需创建角色 `hol-cli-overview-role`（信任主体 `<EC2_SERVICE_PRINCIPAL>`，即 EC2 服务主体，实操时按控制台策略生成器给出的值填入）并附加最小权限策略，示例如下（不含账号 ID 与外部网址）：

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "DescribeInstancesOnly",
      "Effect": "Allow",
      "Action": "ec2:DescribeInstances",
      "Resource": "*"
    },
    {
      "Sid": "DemoBucketOperations",
      "Effect": "Allow",
      "Action": [
        "s3:CreateBucket",
        "s3:DeleteBucket",
        "s3:ListBucket",
        "s3:ListAllMyBuckets",
        "s3:PutObject",
        "s3:GetObject",
        "s3:DeleteObject"
      ],
      "Resource": [
        "arn:aws:s3:::hol-demo-cli-s3-*",
        "arn:aws:s3:::hol-demo-cli-s3-*/*"
      ]
    }
  ]
}
```

注意：`s3:ListAllMyBuckets` 的资源为 `*`，若要更严格可拆成独立语句；录制前请用户确认该策略范围。

## 控制台对应步骤（中文界面）

1. EC2「启动实例」→ 名称 `hol-cli-overview` → Amazon Linux 2023（免费层资格，预装 AWS CLI v2）→ `t3.micro` →「继续操作而不使用密钥对」→ 默认 VPC、自动分配公有 IP、SSH 22 端口。
2. 展开「高级详细信息」→「IAM 实例配置文件」选 `hol-cli-overview-role` → 启动并等待「运行中 + 状态检查通过」。
3. 实例「连接」→ EC2 Instance Connect（默认用户 `ec2-user`）。
4. 终端按 `cli-commands.sh` 执行：帮助 → `describe-instances`（`--query` + `--output table`）→ S3 `mb`/`ls`/`cp`/`ls`/`rb`/`rb --force`/`ls` → `terminate-instances help`。
5. 清理：EC2 选中 `hol-cli-overview` →「实例状态」→「终止实例」→ 等待「已终止」；S3 桶已在演示中删除。

## 预期结果

| 阶段 | 命令 | 预期 |
| :--- | :--- | :--- |
| 帮助 | `aws --help` / `aws ec2 help` / `aws s3 help` | 分别出现可用服务、`describe-instances`、S3 高级命令列表 |
| EC2 查询 | `aws ec2 describe-instances --query ... --output table` | 表格出现 `hol-cli-overview` 对应行：`t3.micro`、`running`、`ap-northeast-1a` |
| 建桶 | `aws s3 mb s3://hol-demo-cli-s3-<日期> --region ap-northeast-1` | 创建成功；`aws s3 ls` 列出该桶 |
| 上传 | `aws s3 cp sample-upload.txt s3://.../` | 上传成功；`aws s3 ls s3://.../` 显示 `sample-upload.txt` |
| 删桶失败 | `aws s3 rb s3://.../` | `BucketNotEmpty`（桶不为空） |
| 删桶成功 | `aws s3 rb s3://.../ --force` | 删除成功；`aws s3 ls` 不再出现该桶 |
| 命名帮助 | `aws ec2 terminate-instances help` | 输出 `terminate-instances` 命令说明与参数示例 |

## 成本与清理

- 仅 1 台 Amazon Linux 2023 t3.micro 实例约 20 分钟，免费额度内 $0；公有 IPv4 与 8 GiB gp3 根卷按分钟折算均不到 $0.01；S3 桶 1 个小对象短时存储 $0；IAM 角色 $0。
- 实验后清理：演示桶在实验最后一步删除 → 终止 `hol-cli-overview` 实例并等待已终止 → 复核实例与根卷无残留。角色 `hol-cli-overview-role` 零费用，可保留复用或手动删除。
- 本目录文件不含真实账号 ID、密钥、Cookie、密码或外部网址。
