# 028 创建 EFS 文件系统

对应课时 `028` 的实操源码与命令模板。演示在东京区（`ap-northeast-1`）默认 VPC 内完成：创建安全组、两台 Amazon Linux 2023 实例、区域型 EFS 文件系统，分别用普通 NFS 客户端与 `amazon-efs-utils` 挂载助手挂载，验证强制传输中加密。

## 文件

| 文件 | 说明 |
| --- | --- |
| `mount-nfs.sh` | 用普通 NFS 客户端挂载 EFS：`bash mount-nfs.sh <EFS-DNS-NAME>` |
| `mount-efs-utils.sh` | 强制传输中加密后，用 `amazon-efs-utils` 加 TLS 重挂：`bash mount-efs-utils.sh <FS-ID>` |
| `README.md` | 本说明 |

## 操作顺序

1. 在默认 VPC 创建安全组 `hol-efs-sg`：入站 SSH 22（任意位置）+ NFS 2049（来源选安全组 `hol-efs-sg` 自身）。
2. 启动两台 Amazon Linux 2023 实例（`hol-efs-inst-a` / `hol-efs-inst-b`），放在两个不同可用区的默认子网，绑定 `hol-efs-sg`，不使用密钥对，用 EC2 Instance Connect 连接。
3. 创建区域型 EFS 文件系统 `hol-efs-demo`：默认 VPC、只保留与实例相同的两个可用区子网、两个挂载目标安全组都选 `hol-efs-sg`、取消自动备份、静态加密与吞吐/生命周期保持默认；等待状态「可用」。
4. 在两台实例上分别执行 `bash mount-nfs.sh <EFS-DNS-NAME>`，确认两台能看到同一个文件。
5. 在 EFS 控制台「文件系统策略」页签勾选「强制传输中加密」并保存；回实例执行 `cd ~ && sudo umount ~/efs-mount`，再次用普通 NFS 挂载会返回拒绝访问。
6. 执行 `bash mount-efs-utils.sh <FS-ID>`：安装 `amazon-efs-utils`，用 `sudo mount -t efs -o tls <FS-ID>:/ ~/efs-mount` 重挂，确认原有文件仍在。
7. 清理：终止两台实例 → 删除 EFS（输入文件系统 ID 确认）→ 删除安全组 `hol-efs-sg`。

## 说明

- 所有 `<EFS-DNS-NAME>`、`<FS-ID>` 均为占位符，请替换为当次控制台显示的实际值；脚本不含任何真实资源 ID、账号或密钥。
- 用量很小，做完记得全部删掉并确认无残留。
- 安全组 NFS 2049 只允许安全组自身访问，不要向公网开放。
