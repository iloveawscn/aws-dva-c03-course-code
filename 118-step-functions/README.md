# 118 创建状态机

这份素材对应 `118` 的课程实操演示，品牌为 **顶云AWS爱好者**。演示全部在 AWS Step Functions 中文控制台完成（Workflow Studio / ASL 代码视图 / 执行页面），全程东京区（`ap-northeast-1`）。状态机名称 `demo-workflow`，类型 Standard，实验结束后请删除。

## 文件说明

| 文件 | 用途 |
| --- | --- |
| `state-machine.json` | 最小可用脱敏 ASL 状态机定义：Pass → Choice → Wait 3 秒 → Parallel（两分支）→ Pass，以及 Fail 默认分支 |
| `execution-input-approved.json` | 主路径输入 `{"approved": true}`（课程主路径演示） |
| `execution-input-rejected.json` | 默认分支输入 `{"approved": false}`（默认分支参考输入） |
| `cleanup.sh` | 删除状态机 `demo-workflow`、按需清理自动新建的执行角色、只读复核 |

## 使用步骤

1. Step Functions 控制台 →「状态机」→「创建状态机」→ 选择编写代码（ASL）方式。
2. 粘贴 `state-machine.json` 全文；名称填 `demo-workflow`；类型保持默认 Standard；执行角色让控制台新建；日志与追踪保持默认 → 点「创建」。
3. 创建完成进入详情页，在 Workflow Studio 视图核对流程图：`Init`（Pass）→ `Check`（Choice）→ `Pause`（Wait 3 秒）→ `FanOut`（Parallel 两分支 `BranchA`/`BranchB`）→ `Done`（Pass），以及默认分支 `Reject`（Fail）。
4. 切到「代码」页签对照 ASL 字段：`StartAt`、`States`、`Type`、`Next`、`End`、`Seconds`、`Branches`。
5. 点「启动执行」：执行名称默认；输入粘贴 `execution-input-approved.json`（`{"approved": true}`）→ 启动；约 3 秒后执行状态成功，执行图绿色路径为 `Init → Check → Pause → FanOut → Done`。
6. 清理：状态机列表选中 `demo-workflow` 删除并确认；若向导新建了执行角色，到 IAM 先解除策略再删角色；状态机列表复核为空（或执行 `cleanup.sh`）。

## 预期输出

- 创建后状态机列表出现 `demo-workflow`，状态为活动（Active）。
- Workflow Studio 图显示 6 个主状态 + 2 条并行分支 + Choice 的默认分支。
- 主路径执行：状态「成功」（Succeeded），耗时约 3 秒以上（含 Wait 3 秒）；输入 `{"approved": false}` 时走 `Reject`，执行失败。

## 成本与安全

- 标准状态机按状态转换次数计费，每月前 4,000 次免费；本实验一次执行约 5 次转换，预期零费用（未开启日志与追踪）。
- 状态机 ARN、执行 ARN 含 12 位账号 ID，分享或截图时请注意隐藏敏感信息；文件不含真实账号 ID、密钥或个人信息；所有资源用完即删。
