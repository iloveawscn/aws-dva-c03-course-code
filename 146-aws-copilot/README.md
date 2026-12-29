# 146 实操：AWS Copilot — 配套说明

本目录是学员可见的配套文件：

- `Dockerfile`：基于 nginx 镜像，把 `index.html` 复制到网页根目录，暴露 80 端口。
- `index.html`：演示页面，显示 `VERSION: copilot-demo`。
- `manifest.yml`：Copilot 服务清单参考模板（`name`、`type`、`image`、`http`、`port`、`cpu`、`memory`、`count` 等字段）；实际文件由 `copilot init` 在演示机上生成。
- `commands.sh`：演示机上从版本检查、`copilot init`、`copilot env init`、`copilot svc deploy` 到 `copilot app delete` 的主流程命令。

## 演示环境要点

- 演示机为亚马逊 Linux 二零二三微型实例，镜头外由用户数据预装 Docker、Git、Copilot CLI，并写入 `~/app` 与默认 VPC 公有子网变量。
- 创建环境时导入默认 VPC 与两个公有子网，复用默认网络，不额外创建 NAT 网关；默认 VPC 本体与默认安全组只读引用。
- 演示机实例角色仅为实验短时附加较宽权限，方便 Copilot 创建 CloudFormation 堆栈、角色、集群与负载均衡器；生产环境应按最小权限拆分角色与策略。
- 收尾先执行 `copilot app delete hol-b10-demo`，再用兜底清理脚本核对并删除演示机、安全组、实例角色与实例配置文件，最后只读复核零残留。
