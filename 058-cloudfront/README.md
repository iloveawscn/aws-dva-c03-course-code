# 058 CloudFront 缓存与行为设置

这份素材对应 `058` 的课程实操演示。演示在 AWS S3 与 CloudFront 中文控制台完成（S3 在东京区 `ap-northeast-1`，CloudFront 为全局服务），纯控制台、无 CloudShell。演示结束后删除 CloudFront 分配、OAC `demo-oac`、三个 S3 桶及其对象。

## 文件说明

| 文件 | 用途 |
| --- | --- |
| `index.html` | 静态网站首页（链接 `/donut.jpg`、`/coffee.jpg`、`/documents.pdf`、`/data-analysis.pdf`） |
| `donut.jpg` / `coffee.jpg` | 自制演示 JPEG 图片（900×600，无第三方版权元数据） |
| `documents.pdf` / `data-analysis.pdf` | 自制演示 PDF 文档（1 页） |
| `static-website-bucket-policy.json` | 静态网站公开读桶策略模板（替换 `<YOUR_BUCKET_NAME>`） |
| `oac-bucket-policy-template.json` | OAC 桶策略模板（替换 `<YOUR_BUCKET_NAME>` 与 `<YOUR_DISTRIBUTION_ARN>`；与 2026 控制台生成策略结构一致） |
| `cleanup.sh` | 禁用分配并轮询已禁用 → 删除分配 → 删除 OAC → 清空并删除三桶 → 只读复核 |

## 使用步骤

1. S3 控制台创建三个桶（名称加当天日期 `YYYYMMDD`）：`demo-static-site-<日期>`、`demo-jpg-<日期>`、`demo-pdf-<日期>`，区域东京，其余默认。
2. 静态网站桶：权限 → 关闭「阻止公共访问」→ 存储桶策略粘贴 `static-website-bucket-policy.json`（替换桶名）→ 保存；对象 → 上传 `index.html`；属性 → 静态网站托管 → 启用，索引文档 `index.html`；用静态网站端点验证页面。
3. `demo-jpg` 桶上传 `donut.jpg`、`coffee.jpg`；`demo-pdf` 桶上传 `documents.pdf`、`data-analysis.pdf`（两桶保持阻止公共访问开启、无公开策略）。
4. CloudFront →「创建分配」：源域选静态网站端点（接受「使用网站端点」），协议 HTTP，默认行为禁用缓存，不启用 WAF，描述填 `demo-cloudfront-cache-behavior-058`；创建并等待状态「已部署」；用分配域名打开首页。
5. 源 →「创建源」：源域选 `demo-jpg` 桶；源访问选「使用源访问控制设置」→ 创建控制设置 `demo-oac`（签名行为默认）→ 复制策略；创建源后到 `demo-jpg` 桶权限页粘贴策略（替换桶 ARN 与分配 ARN）。
6. 再创建 PDF 源站：源域选 `demo-pdf` 桶，复用 `demo-oac`；到 `demo-pdf` 桶权限页粘贴同一策略并替换桶 ARN。
7. 缓存行为 →「创建行为」：`/*.jpg` → `demo-jpg` 源、禁用缓存；`/*.pdf` → `demo-pdf` 源、禁用缓存；默认 `*` 指向静态网站源。
8. 用分配域名验证：首页、`donut.jpg`、`coffee.jpg`、`documents.pdf`、`data-analysis.pdf` 全部可打开。
9. 清理：分配 → 禁用 → 等待状态「已禁用」→ 删除；删除 OAC `demo-oac`；三个桶清空对象（输入「永久删除」）后删桶（输入桶名）；或执行 `SUFFIX=<日期> bash cleanup.sh`。

## 预期输出

- 静态网站端点直接返回首页；分配部署完成后分配域名返回同一首页。
- JPEG/PDF 源站加 OAC 与桶策略后，分配域名下 `/*.jpg` 与 `/*.pdf` 请求分别由对应桶返回；其他路径走静态网站首页（`/`）。
- 若图片/PDF 返回 403：核对 OAC 桶策略的 `AWS:SourceArn` 是否为当前分配 ARN、桶策略是否已保存；若返回 404：核对路径模式拼写与对象名。
- 分配创建与禁用均为异步，需等待状态「已部署」/「已禁用」后再做下一步。

## 成本与安全

- 仅 3 个桶（7 个对象，合计约 0.1 MB）、1 个 CloudFront 分配与 1 个 OAC，浏览器访问数次；用量很小，但分配、OAC 与桶不删会持续占着，实验结束后按顺序全部删除并复核。
- 静态网站桶公开可读仅用于演示；JPEG/PDF 桶保持阻止公共访问，仅允许通过当前分配经 OAC 读取。
- 实际控制台生成的桶策略与 ARN 含 12 位账号 ID，切勿公开真实账号 ID；本仓库文件不含真实账号 ID、密钥或个人信息；所有图片与 PDF 为自制素材。
