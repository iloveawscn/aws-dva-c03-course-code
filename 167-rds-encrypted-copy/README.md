# 167 创建 RDS 加密副本

对应课时 `167` 的实操参考脚本。演示在东京区（`ap-northeast-1`）用中文控制台走完「未加密 RDS 实例 → 手动快照 → 复制并加密 → 从加密快照还原新实例」链路，并验证加密快照不可降级。

## 文件

| 文件 | 说明 |
| --- | --- |
| `copy-encrypted-snapshot.sh` | 参考 AWS CLI 链路：`create-db-snapshot` → `copy-db-snapshot --kms-key-id alias/aws/rds` → `restore-db-instance-from-db-snapshot`（全部参数为占位符） |
| `README.md` | 本说明 |

## 操作顺序

1. 准备未加密实例 `hol-rds-plain`（MySQL 8.4、db.t4g.micro、20 GB gp3、单可用区、不加密）。
2. RDS 控制台 →「数据库」→ `hol-rds-plain` →「维护和备份」→ 快照 → 创建快照 `hol-plain-snap`，等待「可用」。
3. 左侧「快照」→「手动快照」：选中 `hol-plain-snap` →「操作」→「复制快照」→ 标识符 `hol-encrypted-snap` → 启用加密（KMS 密钥保持默认 `aws/rds`）→ 复制 → 等待「可用」。
4. 选中 `hol-encrypted-snap` →「操作」→「复制快照」：观察加密选项锁定不可关闭 → 取消。
5. 选中 `hol-encrypted-snap` →「操作」→「从快照还原」→ 创建数据库实例 `hol-rds-restored`（db.t4g.micro、默认 VPC/子网组/安全组）→ 页面加密已启用（继承只读）→ 创建 → 等待「可用」→「配置」页签确认存储加密已启用、KMS 密钥 `aws/rds`。
6. 清理：删除 `hol-rds-restored` 与 `hol-rds-plain`（不创建最终快照、不保留自动备份、按提示输入确认文字）→ 删除两个手动快照。

## 关键结论

- RDS 数据库创建后不能原地修改加密状态；已有未加密实例只能通过「快照 → 复制并加密 → 从加密快照还原」迁移，还原产生新实例、新端点，应用需更新连接信息。
- 加密快照复制时不能关闭加密，不能通过复制把加密数据降级为未加密。
- 默认 `aws/rds` 是 AWS 托管密钥；客户管理密钥可自定义轮换与权限。静态加密由 KMS 管理，传输中加密需应用连接使用 SSL/TLS。
- 实例与快照按小时/存储计费，演示后立即清理。

## 说明

- 用量很小，做完记得全部删掉并确认无残留。
- 所有脚本不含真实账号 ID、密钥、凭据、个人隐私或网址域名。
