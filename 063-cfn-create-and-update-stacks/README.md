# 创建与更新堆栈（2026 跨区域通用 YAML 模板与清理脚本）

品牌：**顶云AWS爱好者**。本目录对应 `063` 实操课「创建与更新堆栈」：用 CloudFormation 中文控制台创建堆栈 `hol-cfn-demo-stack`（EC2 实例 + 安全组），通过变更集执行原地无中断更新（新增 443 入站规则与 `Environment` 标签），最后删除堆栈自动清零。

## 文件清单

- `1-ec2-base.yaml`：基础模板。参数 `LatestAmiId` 类型 `AWS::SSM::Parameter::Value<AWS::EC2::Image::Id>`，默认 `/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64`，按区域自动解析最新 Amazon Linux 2023 AMI；创建安全组（22 端口）与 `t3.micro` 实例；输出 InstanceId / PublicIp / SecurityGroupId。
- `2-ec2-update.yaml`：更新模板。保留原有资源，新增安全组 443 入站规则与 `Environment: dev` 标签（安全组与实例），触发原地无中断更新。
- `cfn-cli-commands.sh`：与课程演示一致的 CLI 序列：`validate-template` → `create-stack` → `wait` → `describe-stacks` → `create-change-set` → `wait` → `describe-change-set` → `execute-change-set` → `wait` → `delete-stack` → `wait`。
- `cleanup.sh`：幂等删除 `hol-cfn-demo-stack` 并复核（只处理 `hol-cfn-demo-` 前缀堆栈）。
- `README.md`：本说明。

## 2026 纠偏要点

- 旧模板硬编码某个区域的旧 AMI ID，换区即失败；本模板改用 SSM 公共参数动态解析最新 Amazon Linux 2023 AMI，东京区零硬编码一键成功。
- 实例网络属性用 `SecurityGroupIds` 引用安全组；机型用 `t3.micro`。
- 模板使用长格式 `Ref` / `Fn::GetAtt` / `Fn::Base64`，便于 YAML 解析器校验，同时完全等价于短标签写法。

## 控制台对应步骤（中文界面）

1. CloudFormation「创建堆栈」→「使用新资源（标准）」→「上传模板文件」→ `1-ec2-base.yaml` → 「下一步」。
2. 堆栈名称 `hol-cfn-demo-stack`，参数 `LatestAmiId` 保持默认 → 配置堆栈选项保持默认（权限当前用户、失败时回滚开启）→ 提交。
3. 观察「事件」「资源」「输出」「模板」标签页，理解逻辑 ID 与物理 ID。
4. 「堆栈操作 → 创建变更集」→「替换当前模板」→ 上传 `2-ec2-update.yaml` → 变更集名称 `hol-cfn-update-1` → 创建变更集 → 查看变更列表（修改而非替换）→ 执行变更集。
5. 更新完成后核对实例物理 ID 不变、EC2 标签出现 `Environment`、安全组新增 443 规则、实例保持运行。
6. 「删除堆栈」确认；观察事件按依赖顺序删除；EC2 控制台复核实例与安全组已清理。

## 预期结果

- 基础堆栈创建成功：资源页显示 `InstanceSecurityGroup` 与 `MyInstance` 逻辑 ID 及对应物理 ID；输出页显示 InstanceId、PublicIp、SecurityGroupId。
- 变更集预览显示安全组入站规则与标签修改，`Replacement` 为 `False`；执行后堆栈状态更新完成，实例物理 ID 不变。
- 删除堆栈后堆栈列表无 `hol-cfn-demo-stack`，EC2 实例终止、安全组消失。

## 成本与安全

- 只创建 1 台 `t3.micro` 实例与 1 个基础安全组；若账号在免费额度内 `t3.micro` 免费，公网 IPv4 与极小 EBS 用量按分钟折算约 **$0.01**；实验结束后请删除堆栈全部清零。
- 安全组入站 22/443 对 `0.0.0.0/0` 开放仅为演示；生产环境应限制来源网段。
- 堆栈 ARN 与资源 ARN 中的账号 ID 涉及敏感信息请勿外泄，本仓库文件不含真实账号信息。
