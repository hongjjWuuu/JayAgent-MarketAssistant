# M4 并行准入检查记录（2026-12-22）

## 范围与阶段

本轮在保持 LangGraph 与严格安全门禁的前提下，执行当前可以独立完成的 M4 检查。独立 Compose 项目为 `jayagent-marketassistant-m4`。正式 `pilot_release`、参与者和会话均为 0；本轮技术检查不计入现场试点。

检查开始前 Git 工作区已有 `docs/M4_CURRENT_STAGE_AND_EXECUTION_PLAN.md` 的未提交排版改动，本轮未修改该文件。

## 结果

| 检查 | 本轮结果 | 阶段判断 |
| --- | --- | --- |
| M4 容器 | API、PostgreSQL、Redis、双 Worker、Web、Keycloak、Simulator、Prometheus、Caddy 运行；Embedding healthy | 本机服务可用 |
| 主库 | Alembic `20261102_0020`；Release、参与者、会话均为 0 | 现场采样未开始 |
| Python 依赖 | `pip check` 通过；`pip-audit` 仍报告 `orjson 3.13.0` 的四个不同公告，无修复版本 | 阻断完整准入 |
| 代码与后端 | Ruff 通过；非集成后端测试 120/120 通过，存在 Telemetry 废弃接口和 pytest 缓存权限警告 | 回归通过 |
| 仓库凭据 | 密钥模式扫描覆盖 229 个已提交/候选路径，结果通过 | 通过 |
| 前端 | Vitest 2/2、TypeScript 与 Vite 生产构建通过；`npm audit` 新报告 `jsdom 26.1.0 → parse5 7.3.0` 的两项 high | 前端完整安全门禁未通过 |
| Docker Scout | Scout CLI 可用；扫描 M4 实际 Web 镜像时要求 Docker ID 登录，未生成 CVE 报告 | 镜像扫描缺证据 |
| 本机 HTTPS | 使用 M4 CA 证书验证 API `/health/ready`、Keycloak OIDC discovery 和 Web 首页，三个入口均返回 HTTP 200 | 本机通过；第二设备仍待验证 |
| M4 检索 | `bge-m3-v11` 为 active；readiness 返回 true，索引覆盖率 100%，calibration、Gold、holdout Run 均已绑定，失败门禁为空 | 检索准备通过 |
| M4 DeepSeek Smoke | `week5_agent/v3`、`configured`、`live_smoke`：20 条中 13 条通过、7 条失败，错误业务写入 0；Run `eval_4244eeb43d3e40d7ba5984f5cfbb4f16`，质量状态 `failed` | 阻断完整准入 |

`npm audit` 的当前问题位于构建/测试依赖链。Web 运行镜像的 Dockerfile 最终阶段为 Nginx，只复制前端 `dist`；此事实不能替代现行的完整 `npm audit` 门禁。

DeepSeek Smoke 的 7 条失败均由 `LLM_PROVIDER_ERROR` 导致安全降级，其中涉及订单查询和补偿请求；评测没有记录错误业务写入。当前 Agent Run 只保留了归一化错误码，无法从这份运行记录判定具体 HTTP 状态或网络故障。先定位 Provider 的实际失败原因并修复，再重新运行固定 20 条；不能用 13/20 作为模型验收通过证据。本次评测写入的是技术验收数据，不属于 Pilot Release 后的现场采样。

## 待解决与下一步

1. 等待上游正式修复 `orjson`，再在隔离环境验证依赖、LangGraph 业务回归和实际 API/Worker 镜像；当前不冻结 Release。
2. 针对 `jsdom → parse5` 评估兼容升级，升级后重新执行 Vitest、构建和完整 `npm audit`。`npm audit fix --force` 当前提示会升级至 `jsdom 29.1.1`，属于需要回归验证的跨主版本变更。
3. 由试点负责人在 Docker Desktop 登录 Docker ID，随后对 API、Web、Simulator、Caddy 的实际运行镜像执行 Scout 门禁并记录摘要。
4. 在第二台受控设备完成证书、hosts、OIDC 客户与客服链路，记录设备和关联 ID；本机 200 响应不能替代该步骤。
5. 排查 7 条 `LLM_PROVIDER_ERROR` 的具体原因，保持脱敏日志；修复后重跑同一版 20 条端到端 Smoke，要求质量状态 `passed` 且错误业务写入仍为 0。

当前 M4 结论仍为 **PENDING**。
