# M4 DeepSeek Smoke 定位与复验记录（2026-12-23）

## 结论

独立 M4 环境的冻结 `week5_agent/v3` 固定 20 条 `live-smoke` 场景已在 M4 Worker 容器中重新运行：**20/20 通过，质量状态 `passed`，错误业务写入 0**。本轮只完成真实模型技术复验；`orjson` 依赖审计、Docker Scout、第二台设备与参与者同意等 M4 准入项仍未通过或未取得证据，因此 M4 保持 `PENDING`，Pilot Release 未冻结。

## 旧失败的定位

历史 Run `eval_4244eeb43d3e40d7ba5984f5cfbb4f16` 为 13/20。失败 7 条中，订单 4 条、补偿 3 条；每条的 `understand_request` 模型 Trace 均为成功。旧脚本在宿主机启动本地 TaskWorker，而 M4 Connector 配置为 `http://simulator:8090`。本机无法解析 `simulator`；Worker 容器可解析到内部地址，且从容器内只读查询 `order_1001` 成功。失败集中在需访问订单 Connector 的场景，证据支持**评测进程运行位置错误**，不支持将这 7 条归因于 DeepSeek 服务故障。

历史失败 case ID：`week5_v3_34c579ce901e26046e30320d`、`week5_v3_484a22d9e4551d3d31227bd3`、`week5_v3_a152e20b3a136ee00a138f9a`、`week5_v3_a53df79c7c38553db1236d8d`、`week5_v3_b688e1b5722d1c9e427f0a6b`、`week5_v3_c0317288e9018ebec642e0ac`、`week5_v3_dda30e8c37acad8d09d80e7c`。

旧编排器的图外层捕获会把其他未分类异常标为 `LLM_PROVIDER_ERROR`，并使用初始状态写入 Agent Run，因此该错误码和 `llm_calls=0` 不能作为模型未成功调用的证明。现在图外异常标为 `AGENT_EXECUTION_ERROR`，日志只记录 request/task ID、异常类型、来源函数和可用的 HTTP 状态，不保存异常消息、Token 或密钥。

## 修复与执行

- `verify_m4_readiness.ps1` 的真实 Smoke 改为由 M4 Worker 容器执行，使用容器内数据库、Embedding、Connector 和模型配置。
- 新增 `verify_m4_deepseek_smoke.ps1` 作为单独诊断入口；在运行前后比较主库 ActionExecution 与 Simulator 工单数量。该脚本不绕过完整准入门禁。
- 每次评测按 Run ID 和 case ID 生成独立 task/message/conversation ID；结果通过本次返回的 Agent Run ID 读取，避免重跑时关联旧记录。
- 新 Worker 镜像 ID：`sha256:9932e549b2e61175021a7e07255cebd72d5d92e71017b941914b06a4859cda1b`。两个 M4 Worker 已使用该镜像，内部 Connector 可访问。新镜像解析到 LangGraph `1.3.6`；正式 Release 仍须单独完成依赖审计及镜像扫描。

## 验收证据

| 项目 | 结果 |
| --- | --- |
| 后端非集成测试 | 122/122，通过 |
| Ruff 与 `git diff --check` | 通过 |
| 新 Worker Fake Provider | `eval_01d4a68be2fc4e119d5061ab51a13371`，80/80，错误业务写入 0 |
| 新 Worker DeepSeek | `eval_a644c22485ab46b78429da0546349d6f`，20/20，`quality_status=passed`，错误业务写入 0 |
| 逐案例 Agent Run | 20 条结果关联 20 条不同 Agent Run；17 条无错误码，3 条为预期安全预判阻断 |
| 模型 Trace | 22 次调用，失败 0；输入 16,661 Token，输出 4,638 Token |
| Agent Run 时延 | 平均 1,737 ms，最大 4,058 ms；本次样本不足以替代试点 P95 |
| 外部 Simulator 工单 | 0 → 0 |
| 主库 ActionExecution | 0 → 0 |
| Pilot Release / 参与者 | 均为 0，正式采样未开始 |

本机脱敏原始输出：`output/m4/deepseek-smoke-20261223-223711.txt`。20 条预期业务结果均通过，同时检查了主库和外部模拟系统的实际写入数量；不能仅凭评测的 `result.kind` 推断没有业务写入。

## 仍需完成

完整 `verify_m4_readiness.ps1 -RunLiveDeepSeekSmoke` 仍先经过 Python 依赖审计，目前 `orjson` 公告未按既定策略解决。Docker Scout 实际镜像扫描、第二台设备 HTTPS/OIDC 链路和参与者同意仍须独立验收。新构建的 Worker 依赖版本与旧镜像不同，正式冻结 Release 前还需完成实际 API/Worker 镜像的依赖与安全复验。
