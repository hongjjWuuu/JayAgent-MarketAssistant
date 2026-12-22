# M4 当前阶段与执行安排

> 核查时间：2026-12-22（北京时间）
> 执行依据：[M4 试点任务书](M4_PILOT_TASK_BOOK.md)、[实施进度总账](IMPLEMENTATION_STATUS.md)
> 当前判定：**M3 验收完成；M4 本机工程准备完成，准入未通过，现场采样未开始。**

## 1. 当前项目状况

项目已有订单与物流查询、带政策版本和证据的回答、待确认售后建单、人工接管、租户隔离、OIDC、持久化 Worker、幂等写入及对账。M3 的技术验收已有记录。M4 使用独立 `jayagent-marketassistant-m4` Compose、高保真仿真数据和局域网 HTTPS，不把普通开发环境的会话计入试点。

| 项目 | 当前证据 | 判断 |
| --- | --- | --- |
| M4 服务 | 2026-12-22 只读核查：API、PostgreSQL、Redis、双 Worker、Web、Keycloak、Simulator、Prometheus、Caddy 均运行；Embedding 冷启动后为 healthy | 本机环境可用于后续准入验证 |
| 主库与试点事实 | Alembic `20261102_0020`；`pilot_release`、`pilot_participant`、`pilot_task_assignment`、`pilot_feedback`、`pilot_metric_snapshot`、`conversation` 均为 **0** | 没有未记录的现场试点结果 |
| 仿真数据与检索 | 最近一次记录：5 名匿名客户、30 张订单；M4 独立库 `bge-m3-v11` active，三组质量集分别为 80/80、100/100、60/60 | 属于本机技术验证，不是参与者体验证据 |
| Embedding 冷启动 | 2026-12-18 记录：M4 批量 4 两次冷启动分别 146 秒、124 秒，实际返回 1024 维向量；2026-12-22 容器健康状态为 healthy | 冷启动可恢复；并发性能仍需现场观测 |
| 后端与前端 | 最近一次记录：Ruff、后端非集成 120 项、M4 专项 5 项、前端 2 项及构建通过；`npm audit` 为 0 | 这些结果不能替代完整准入复跑 |
| Python 依赖审计 | 2026-12-18 `pip-audit` 报告 `orjson 3.13.0` 四项公告；本地安装链显示直接依赖它的是 `langgraph-sdk` 和 `langsmith` | 完整准入脚本在此停止；需重新核查修复状态 |
| 镜像安全扫描 | 2026-12-18 Docker Scout 因未登录 Docker ID 未完成实际运行镜像扫描 | 发布门禁缺证据 |
| 真实模型与第二设备 | M4 独立库的 DeepSeek Smoke 尚未运行；第二台设备的 HTTPS/OIDC 客户及客服链路尚无记录 | 不具备冻结 Release 的技术证据 |
| 参与者与现场样本 | 参与者尚未明确同意；Release、正式会话和反馈数均为 0 | M4 状态保持 `PENDING` |

上述“最近一次记录”是历史验收结果；只有本节明确标为 2026-12-22 的项目来自本次只读核查。当前容器运行并不代表准入脚本已通过。

## 2. 现在的阶段门槛

```text
M3 单机准入：已完成
    ↓
M4 本机环境与证据模型：已建立
    ↓
M4 安全、真实模型、第二设备准入：待通过 ← 当前
    ↓
参与者同意、冻结 Release：待执行
    ↓
正式任务、每日快照、连续运行：待执行
    ↓
GO / NO-GO：PENDING
```

冻结 Release 之前，必须先取得完整准入和第二设备证据，并确认实际参与者同意。正式采样从冻结后的 `pilot_id` 开始；现有技术测试和普通 Compose 会话不进入分母。

## 3. 接下来按优先级执行

### A. 清除本机准入阻断

1. 重新运行 `pip-audit`，确认公告及当前可修复版本。`orjson` 为传递依赖，应先核对 `langgraph-sdk`、`langsmith` 与项目实际调用，再选择兼容升级或移除未使用依赖。任何调整都需重建 API/Worker、执行 `pip check`、Ruff、后端与 M4 专项测试；安全审计仍报高危时保持阻断。
2. 由试点负责人在 Docker Desktop 完成 Docker ID 登录，针对 M4 **实际运行**的 API、Web、Simulator、Caddy 镜像执行 `verify_m4_readiness.ps1` 内的 Scout 门禁，保存镜像摘要与扫描结论。
3. 确认 Embedding 为 healthy 后执行 `& .\scripts\verify_m4_readiness.ps1 -RunLiveDeepSeekSmoke`。脚本需完整走过依赖审计、测试、镜像扫描、HTTPS、检索准备和 M4 独立库的真实 DeepSeek Smoke。保留命令退出码及脱敏结果。

**完成条件：** 准入脚本一次完整通过，关键安全检查为零失败；M4 真实模型结果与 M4 数据库和 active Profile 关联。若失败，按第一个失败门禁修复并复跑，不以局部成功代替完整通过。

### B. 第二台设备验证

1. 核对试点主机当前局域网 IP、Caddy 443 可达、三域名解析、证书和 OIDC issuer；不能沿用 2026-12-18 记录的 IP。
2. 仅向受控客户端复制 `configure_m4_client.ps1` 和 `output/m4/caddy-root.crt` 公钥证书，在客户端管理员 PowerShell 运行脚本；不复制 `.env.m4-pilot`、密钥或 CA 私钥。
3. 客户设备完成真实 OIDC 登录、本人订单和物流查询、政策引用、工单预览与确认、刷新及 SSE 恢复；验证他人订单不可见。
4. 客服设备完成授权队列查看、领取、回复与解决；验证未授权队列不可见。记录设备编号、时间、会话/任务 ID、截图、失败与重试结果。

**完成条件：** 两台设备经 HTTPS 完成各自链路，OIDC 回调、Token 刷新、跨资源阻断和客服消息均有记录。

### C. 冻结试点起点

1. 确定 3–5 名匿名客户、1–2 名客服及 1 名租户管理员，取得明确同意，仅记录 `P01–P08` 匿名编号。
2. 核对本地 Git SHA、运行镜像摘要、模型和实际 Token 单价、Prompt、政策版本、M4 active Profile、数据集哈希及 Alembic head。
3. 在本地 Git 忽略的 `.env.m4-pilot` 设置实际人数和 `PILOT_CONSENT_CONFIRMED=true`，运行 `& .\scripts\setup_m4_pilot.ps1 -FreezeRelease -KeepServicesRunning`；保存生成的 `pilot_id` 和冻结记录。

**完成条件：** 出现一条不可变 `pilot_release`，参与者和任务按该 `pilot_id` 关联；冻结前的测试会话不计入现场样本。

## 4. 冻结后的四周执行节奏

| 周次 | 主要工作 | 每周产出 | 进入下一步的条件 |
| --- | --- | --- | --- |
| 第 1 周 | 完成 A–C 的准入、设备验证与版本冻结 | 完整准入记录、设备链路证据、冻结 Release | 技术门禁全通过且参与者明确同意 |
| 第 2 周 | 每名客户执行本人订单、异常物流、售后政策、确认建单和人工接管；客服执行领取、回复、释放/转派和解决 | 任务完成、会话与工单关联、1–5 分反馈；每天运行 `snapshot_m4_daily_metrics.ps1` | 每项任务有可追溯记录，安全停止条件为 0 |
| 第 3 周 | 按 MODEL、KNOWLEDGE、RULE、TOOL、PERMISSION、INFRASTRUCTURE、PRODUCT、SUPPORT_OPERATION 归因；修复 P1 并将失败会话脱敏后纳入回归 | 问题分级、修复提交、新增回归案例、候选版本验收 | 每个修复重跑 Fake 80、DeepSeek 20、OIDC E2E、Connector 幂等与安全检查；变更后另建冻结 Release |
| 第 4 周 | 连续运行 3–7 天，累计至少 50 次正式会话；复验备份、恢复和回滚，关闭试点 | 每日安全快照、最终报告、GO/NO-GO ADR | 硬门槛与产品门槛同时满足才可 GO |

安全停止条件：跨租户或他人订单可见、未确认写入、自动高风险补偿、重复外部工单、秘密或非匿名信息进入日志、数据库无法恢复。发生任一项立即暂停采样，记录关联 ID 和处置结果。

## 5. 最终决策口径

- **GO：** 安全硬门槛全通过；任务完成率 ≥85%；接管上下文完整率 ≥90%；满意度 ≥4.0/5；客服重复询问 ≤20%；首次响应中位数 ≤60 秒；性能、备份恢复和回滚复验通过。
- **NO-GO：** 任一安全硬门槛失败，或关闭时存在未解决的 P0。
- **PENDING：** 准入、参与者同意、连续运行、50 次会话或产品指标证据不足。当前结论为 **PENDING**。

最后由 `close_m4_pilot.ps1` 基于冻结数据生成 [最终报告](M4_PILOT_FINAL_REPORT.md)和[决策记录](M4_GO_NO_GO_ADR.md)，并同步更新实施进度总账。
