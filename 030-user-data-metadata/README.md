# 030 使用 User Data 与 Metadata

对应课时 `030` 的实操脚本。演示在东京区（`ap-northeast-1`）默认 VPC 内完成：两台实例对比 IMDSv1 与 IMDSv2，再用用户数据脚本在首次启动时安装 httpd 并渲染实例元数据网页。

## 文件

| 文件 | 说明 |
| --- | --- |
| `user-data-web.sh` | 用户数据脚本（Amazon Linux 2023）：安装并启动 httpd，用 IMDSv2 令牌读取 instance-id / ami-id / instance-type，写入 `/var/www/html/index.html`；无任何硬编码凭据 |
| `metadata-commands.sh` | 元数据命令对照：IMDSv1 直接读、IMDSv2 取令牌再读、不带令牌返回 401 的对照 |
| `README.md` | 本说明 |

## 操作顺序

1. 在默认 VPC 创建安全组 `hol-web-sg`：入站 SSH 22 与 HTTP 80 来源任意位置（实际使用请收紧来源）。
2. 启动实例 `hol-imds-v1`：Amazon Linux 2023、t3.micro、在没有密钥对的情况下继续、安全组 `hol-web-sg`；高级详细信息 → 元数据版本改为「V1 和 V2」。
3. 启动实例 `hol-imds-v2`：其余同上，元数据版本保持默认「仅 V2」（令牌必需）。
4. 连接 `hol-imds-v1`（EC2 Instance Connect，用户 `ec2-user`），执行 `metadata-commands.sh` 的 IMDSv1 部分：直接 `curl` 读取 `instance-id`、`ami-id`、`instance-type`、`placement/availability-zone`。
5. 连接 `hol-imds-v2`：直接 `curl` 返回 401；按 `metadata-commands.sh` 的 IMDSv2 部分，先 `PUT /latest/api/token`（TTL 请求头）取令牌，再带 `X-aws-ec2-metadata-token` 请求头读取。
6. 在 `hol-imds-v2` 把 `user-data-web.sh` 写成 `~/user-data.sh`（`cat <<'EOF' > ~/user-data.sh`），`chmod +x` 后 `sudo bash ~/user-data.sh`；浏览器打开实例公有 IP，网页显示实例 ID、AMI ID、实例类型。
7. 启动实例 `hol-user-data`：高级详细信息 → 用户数据粘贴同一脚本 → 启动 → 等 1–2 分钟 → 浏览器打开公有 IP 验证；查看「操作 → 实例设置 → 编辑用户数据」。
8. 清理：终止三台实例 → 删除安全组 `hol-web-sg`。

## 说明

- 用户数据脚本不含任何硬编码凭据、密码或访问密钥，只使用 IMDSv2 短期令牌；本实验不附加实例角色。
- 用户数据默认只在实例首次启动时执行一次；运行中不能编辑，停止后可以编辑，改动在下次启动时生效。
- 用量很小，做完记得全部删掉并确认无残留。
- 所有脚本不含真实账号 ID、密钥、凭据、个人隐私或网址域名。
