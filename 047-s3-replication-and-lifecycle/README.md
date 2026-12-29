# 配置复制与生命周期规则（策略模板、生命周期规则与清理脚本）

品牌：**顶云AWS爱好者**。本目录对应 `047` 实操课「配置复制与生命周期规则」：创建东京源桶 `hol-rep-src-<当天日期>` 与新加坡目标桶 `hol-rep-dst-<当天日期>`（均开启版本控制），在源桶创建跨区域复制规则（控制台自动创建 IAM 角色），上传测试文件验证复制；再创建生命周期规则（三十天转 Standard-IA、九十天转 Glacier Flexible Retrieval、三百六十五天过期删除），最后清空两桶所有版本与删除标记、删桶并删除复制角色。

## 文件清单

- `s3-trust-policy.json`：复制角色信任策略模板（已脱敏占位模板），允许 S3 服务执行 `sts:AssumeRole`；`<S3_SERVICE_PRINCIPAL>` 为占位符。
- `s3-replication-permissions.json`：复制角色权限策略模板（已脱敏占位模板）：读源桶复制配置/列表、读源桶对象版本、向目标桶复制对象/删除/标签；`<SOURCE_BUCKET_NAME>`、`<DESTINATION_BUCKET_NAME>` 为占位符，对象级资源保留 `/*`。
- `lifecycle-rule.json`：生命周期规则 JSON（当前版本 30 天转 `STANDARD_IA`、90 天转 `GLACIER`、365 天过期删除），可用 `put-bucket-lifecycle-configuration` 复用。
- `sample-upload.txt`：纯文本测试文件（无隐私/版权内容）。
- `cleanup.sh`：清空两桶所有对象版本与删除标记 → 删除两桶 → 删除指定复制角色（先解绑/删除策略）；仅处理 `hol-rep-src-` / `hol-rep-dst-` 前缀桶。
- `README.md`：本说明。

## 占位符替换

| 占位符 | 替换为 |
| :--- | :--- |
| `<S3_SERVICE_PRINCIPAL>` | 控制台策略生成器给出的 S3 服务主体值 |
| `<SOURCE_BUCKET_NAME>` | 源桶名 `hol-rep-src-<当天日期>` |
| `<DESTINATION_BUCKET_NAME>` | 目标桶名 `hol-rep-dst-<当天日期>` |

## 使用方式

在中文控制台操作；实验后清理：

```bash
bash cleanup.sh \
  --src "hol-rep-src-$(date +%Y%m%d)" \
  --dst "hol-rep-dst-$(date +%Y%m%d)" \
  --role "<控制台自动创建的复制角色名>"
```

可选：通过 CLI 应用生命周期规则（与 `lifecycle-rule.json` 一致）：

```bash
aws s3api put-bucket-lifecycle-configuration \
  --bucket "hol-rep-src-$(date +%Y%m%d)" \
  --lifecycle-configuration file://lifecycle-rule.json \
  --region ap-northeast-1
```

## 控制台对应步骤（中文界面）

1. S3「创建存储桶」→ 源桶 `hol-rep-src-<当天日期>` → 东京 `ap-northeast-1` →「存储桶版本控制」启用。
2. S3「创建存储桶」→ 目标桶 `hol-rep-dst-<当天日期>` → 新加坡 `ap-southeast-1` →「存储桶版本控制」启用。
3. 源桶「管理 → 复制规则 → 创建复制规则」→ 名称 `hol-rep-rule` → 应用于所有对象 → 目标选本账户目标桶 → IAM 角色「创建新角色」→ 保存（不启用批量复制）。
4. 源桶「对象 → 上传」→ `sample-upload.txt` → 等复制异步完成后到目标桶刷新确认。
5. 源桶「管理 → 生命周期规则 → 创建生命周期规则」→ 名称 `hol-demo-lifecycle` → 应用于所有对象 → 30 天 Standard-IA、90 天 Glacier Flexible Retrieval、365 天过期删除 → 查看时间轴预览 → 保存。
6. 版本控制演示：再次上传同名文件 →「显示版本」两个版本 → 删除生成删除标记 → 删除删除标记恢复对象。
7. 清理：两桶「显示版本」全选版本与删除标记删除 → 删除两桶（输入桶名确认）→ IAM 删除复制角色（先删内联策略）。

## 预期结果

- 两桶均显示版本控制已启用；源桶复制规则状态已启用。
- 上传 `sample-upload.txt` 后目标桶（新加坡）出现同名对象并带独立版本 ID。
- 生命周期规则时间轴预览显示 30/90/365 天三个节点；规则保存后不会立刻转换。
- 清理后存储桶列表无 `hol-rep-` 前缀桶，IAM 角色列表无自动创建的复制角色。

## 考点与成本

- 复制前提：源桶和目标桶都必须启用版本控制；只复制规则生效后新上传的对象，已有对象需 S3 批量复制。
- 复制权限：信任策略允许 S3 服务代入角色；权限策略允许读源桶版本并向目标桶复制对象/删除/标签（`/*`）。
- 复制异步：可用复制延迟指标监控；删除标记复制取决于规则选项。
- 生命周期：转换按对象创建天数计算；Standard-IA 最短计费 30 天、Glacier Flexible Retrieval 最短计费 90 天；转换异步。
- 版本控制：普通删除只加删除标记，删除删除标记可恢复；彻底删除需指定版本 ID。
- 实验只有几个小对象与版本/删除标记，短时存储与请求在免费额度内，费用 **$0**；实验结束后按 `cleanup.sh` 清理。
- 桶 ARN、角色 ARN 与账号 ID 涉及敏感信息请勿外泄，本仓库文件不含真实账号信息。
