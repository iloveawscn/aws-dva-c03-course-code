# 026 创建并挂载 EBS 卷 — 演示素材、异步终态与清理脚本

品牌：**顶云AWS爱好者**。本目录对应 `026` 实操课「创建并挂载 EBS 卷」：在东京区两个可用区各启动一台 Amazon Linux 2023 t3.micro 实例，创建 10 GiB gp3 数据卷并挂载到第一台实例，写数据后拍快照，再在另一个可用区从快照创建新卷挂到第二台实例，验证数据跨可用区迁移，最后清理全部实例、卷、快照与安全组。

## 文件清单

- `ebs-lab-commands.sh`：实例端命令清单（`lsblk -e 7`、`mkfs`、`mount`、`/etc/fstab`、写数据；B 实例直接挂载验证）。设备名以 `lsblk` 实际输出为准。
- `cleanup.sh`：按固定演示名清理：终止 `hol-ebs-a`/`hol-ebs-b` → 等根卷随实例删除 → 等数据卷 `available` 后删除 `hol-ebs-data-a`/`hol-ebs-data-b` → 删除快照 `hol-ebs-snap` → 删除安全组 `hol-ebs-demo-sg`。只处理固定演示名与标签。
- `README.md`：本说明。

## 演示资源命名

| 资源 | 名称 | 可用区 / 说明 |
| :--- | :--- | :--- |
| 实例 A | `hol-ebs-a` | `ap-northeast-1a`，AL2023，t3.micro，无密钥对，EC2 Instance Connect（`ec2-user`） |
| 实例 B | `hol-ebs-b` | `ap-northeast-1c`，AL2023，t3.micro，无密钥对，复用安全组 |
| 安全组 | `hol-ebs-demo-sg` | 放行 SSH 22 端口（实验来源先放开，实验结束后请删除） |
| 数据卷 A | `hol-ebs-data-a` | 10 GiB gp3，`ap-northeast-1a`，附加到 `hol-ebs-a`，设备名以 `lsblk` 为准（通常 `nvme1n1`） |
| 快照 | `hol-ebs-snap` | 对 `hol-ebs-data-a` 创建，区域级，等待「已完成」 |
| 数据卷 B | `hol-ebs-data-b` | 从 `hol-ebs-snap` 创建，10 GiB gp3，`ap-northeast-1c`，附加到 `hol-ebs-b` |

## 控制台对应步骤（中文界面）

1. EC2「启动实例」→ `hol-ebs-a` → AL2023（免费层资格）→ `t3.micro` →「继续操作而不使用密钥对」→ 网络设置点「编辑」：默认 VPC、子网 `ap-northeast-1a`、自动分配公有 IP 启用、新建安全组 `hol-ebs-demo-sg` 放行 SSH 22 端口 → 启动，等「运行中 + 状态检查通过（2/2）」。
2. 再启动 `hol-ebs-b`：子网 `ap-northeast-1c`，复用 `hol-ebs-demo-sg`，其余同上；确认两台实例在不同可用区且均运行中。
3. EC2「卷 → 创建卷」→ gp3、10 GiB、`ap-northeast-1a` → 创建；等状态从「正在创建」→「可用」；命名 `hol-ebs-data-a`。
4. 连接 `hol-ebs-a`（EC2 Instance Connect）→ `sudo lsblk -e 7` 看根盘 → 卷页面选中 `hol-ebs-data-a`「操作 → 附加卷」→ 选 `hol-ebs-a`（只显示同可用区实例）→ 设备名默认 → 等卷「使用中」→ 终端再 `sudo lsblk -e 7` 确认 10 GiB 新盘（通常 `nvme1n1`；备选 `xvdf`）。
5. 实例终端：`sudo mkfs -t ext4 /dev/nvme1n1`（按实际设备名）→ `sudo mkdir /data` → `sudo mount /dev/nvme1n1 /data` → `df -h` → 追加 `/etc/fstab` 一行（`tee -a`）并 `cat` 复核 → `cd /data` → `sudo touch testfile.txt`、`sudo mkdir myfolder` → `ls` 确认。
6. 卷页面选中 `hol-ebs-data-a`「操作 → 创建快照」→ 名称 `hol-ebs-snap` → 等快照从「待处理」→「已完成」。
7. 快照页面选中 `hol-ebs-snap` →「操作 → 创建卷」→ gp3、10 GiB、`ap-northeast-1c` → 命名 `hol-ebs-data-b` → 等「可用」→ 附加到 `hol-ebs-b` → 等「使用中」→ 连接 `hol-ebs-b` → `sudo lsblk -e 7` → `sudo mkdir /data` → `sudo mount ... /data`（不再 `mkfs`）→ `cd /data` → `ls` 应看到 `testfile.txt` 与 `myfolder`。
8. 清理：终止 `hol-ebs-a` 与 `hol-ebs-b` → 等「已终止」→ 等根卷消失、数据卷变「可用」→ 删快照 `hol-ebs-snap` → 删 `hol-ebs-data-a`、`hol-ebs-data-b` → 删安全组 `hol-ebs-demo-sg` → 四类列表验空。

## 异步终态确认清单（不得抢拍）

| 操作 | 中间态 | 必须等待的终态 |
| :--- | :--- | :--- |
| 启动实例 | 待处理 / 正在初始化 | 状态「运行中」+ 状态检查 2/2 通过 |
| 创建卷 | 正在创建 | 状态「可用」 |
| 附加卷 | 正在附加 | 状态「使用中」（终端 `lsblk` 可见） |
| 创建快照 | 待处理 | 状态「已完成」 |
| 从快照创建卷 | 正在创建 | 状态「可用」 |
| 终止实例 | 正在关闭 | 状态「已终止」；根卷从卷列表消失；数据卷变「可用」 |
| 删除卷 / 快照 / 安全组 | 删除中 | 列表不再显示对应资源 |

## 设备名与 fstab 说明

- **Nitro 实例（t3）**：EBS 数据盘在操作系统内通常显示为 `/dev/nvme1n1`（根盘 `/dev/nvme0n1`）；控制台建议的设备名可能与客体设备名不同，必须以 `sudo lsblk -e 7` 实际输出为准。老式 Xen 实例可能显示 `/dev/xvdf`。
- **fstab**：`<device> /data ext4 defaults,nofail 0 2`；`nofail` 防止盘不在时阻塞启动；生产更推荐 `UUID=<uuid>` 代替设备路径，避免设备名漂移。
- **B 实例**：本实验不重复写 fstab，生产环境按需参照 A 实例格式添加。

## 成本预估（东京区，约 2 小时含重录余量）

| 资源 | 用量 | 费用 |
| :--- | :--- | :--- |
| EC2 t3.micro × 2 | 约 2 小时 | 免费额度 750 小时/月内 $0 |
| EBS gp3 根卷 + 数据卷 | 2×8 + 2×10 = 36 GiB | 免费额度 30 GiB；超出 6 GiB 约 $0.48/月，折算 < $0.01 |
| EBS 快照 | 10 GiB | 免费额度 2 GiB；超出 8 GiB 约 $0.40/月，折算 < $0.01 |
| 公有 IPv4 × 2 | $0.005/小时/个 | 约 $0.02 |
| 安全组 | — | $0 |
| **合计** | | **免费额度内 $0；最坏 < $0.05**，需用户确认后执行 |

## 安全与交付说明

- 本目录文件不含真实账号 ID、密钥、Cookie、密码或外部网址。
- 所有删除操作均在清理阶段执行，只处理固定演示名；清理脚本带名称保护并等待终态。
