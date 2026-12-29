# 080 使用环境变量

这份素材对应 `080` 的课程实操演示，品牌为 **顶云AWS爱好者**。函数代码在 Lambda 控制台粘贴，密钥在 KMS 控制台创建，运行时 Python 3.13。

## 文件说明

| 文件 | 用途 |
| --- | --- |
| `lambda_function.py` | 版本 1：明文读取环境变量，演示加密前的暴露问题 |
| `lambda_function_encrypted.py` | 版本 2：DB_PASS 单独加密后，用 KMS 解密的升级版代码 |
| `environment-variables.json` | 三对演示变量的键值清单（DB_HOST / DB_USER / DB_PASS，全部为演示假值） |
| `test-event.json` | 测试事件内容（保持默认模板即可，仅备查） |
| `cleanup.sh` | 删函数 → KMS 计划密钥删除（7 天）→ 删日志组 → 只读复核 |

## 使用步骤

1. Lambda 控制台创建函数 `environmentvartest`（Python 3.13，默认执行角色），粘贴 `lambda_function.py` 并部署。
2. 「配置 → 环境变量 → 编辑」按 `environment-variables.json` 添加三对键值（先不加加密）。
3. 「测试」页签创建事件 `test` 并运行：日志输出里密码为明文，这就是要解决的问题。
4. KMS 控制台创建对称密钥，别名 `my-env-key-test`；密钥用户加入函数执行角色；密钥策略保持默认。
5. 回环境变量编辑页展开「加密配置」：启用加密辅助程序、选 `my-env-key-test`，并给 `DB_PASS` 单独点「加密」，保存。
6. 粘贴 `lambda_function_encrypted.py` 并部署，重新测试：日志先打印密文，再打印解密后的明文。
7. 实验结束执行 `cleanup.sh`：先删函数，再计划密钥删除（最短 7 天，等待期不计费、可随时取消），最后删日志组。

## 预期输出

- 版本 1：`Connected to <host> as <user> with <password>` —— 三个值全部明文可见。
- 版本 2：`Encrypted DB_PASS:` 打印一长串密文；`Decrypted DB_PASS:` 打印原明文；连接行使用解密后的值。

## 成本与安全

- Lambda 与 CloudWatch Logs 在免费额度内；客户管理的密钥按月约 1 美元，仅用几分钟即计划删除，折算约 $0.03，计划删除等待期不计费。
- 文件中的变量值均为演示假值，不含真实账号 ID、密钥或个人信息；实验资源用完即清。
