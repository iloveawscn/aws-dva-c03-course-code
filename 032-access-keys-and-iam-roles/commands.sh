#!/usr/bin/env bash
# 顶云AWS爱好者 - 访问密钥与 IAM 角色演示命令清单（EC2 实例内执行）
# 安全红线：真实访问密钥/秘密访问密钥不得写入本文件、画面、字幕或日志。
# 测试桶名用当天日期生成，保证全局唯一且可重复执行。

BUCKET_NAME="hol-demo-$(date +%Y%m%d)"

# 1) 无凭证时执行：预期报错 Unable to locate credentials
aws s3 ls

# 2) 交互式配置访问密钥（值只在本地输入，切勿提交到任何仓库）
#    依次输入：访问密钥 ID / 秘密访问密钥 / 默认区域（如 ap-northeast-1）/ 输出格式留空
aws configure

# 3) 创建全局唯一的测试桶并验证权限
aws s3 mb "s3://$BUCKET_NAME"
aws s3 ls

# 4) 演示明文落盘位置（敏感！仅本地查看，勿截图外传或提交到代码仓库）
cat ~/.aws/config
cat ~/.aws/credentials

# 5) 删除明文凭证文件，回到无凭证状态
rm -rf ~/.aws/*

# 6) 到 IAM 控制台停用并删除刚才的访问密钥后，再执行第 1 条确认报错恢复
aws s3 ls

# 7) 挂载 IAM 角色（控制台：EC2 -> 操作 -> 安全 -> 修改 IAM 角色）后执行：
aws s3 ls        # 预期列出桶；此时 ~/.aws 目录仍为空，凭证为临时凭证不落盘
ls -a ~          # 预期看不到 .aws 目录

# 8) 清理：删除测试桶，再回 EC2 终止实例
aws s3 rb "s3://$BUCKET_NAME"
