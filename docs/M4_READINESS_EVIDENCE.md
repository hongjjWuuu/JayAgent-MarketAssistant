# M4 准入证据汇编

本文件按时间保存 M4 准入工作的历史记录。每节保留原始记录的事实、日期和命令；早期结论仅代表当时状态，当前判定以 [M4 试点任务书](M4_PILOT_TASK_BOOK.md) 和 [实施进度总账](IMPLEMENTATION_STATUS.md) 为准。原文件仍可从 Git 历史恢复。

## 当前证据索引

| 主题 | 最新记录 | 当前结论 |
| --- | --- | --- |
| Python 依赖审计 | 2026-12-24 复验连接代理超时 | `orjson` 门禁仍待通过 |
| 前端依赖与 OIDC | 2026-12-23 | 前端单项验证通过，第二设备待验证 |
| DeepSeek Smoke | 2026-12-23 | Fake 80/80、真实模型 20/20，错误业务写入 0 |
| Docker Scout | 2026-12-24 | API、Web、Simulator、修复后的 Caddy 四镜像阻断扫描通过 |
| M4 完整准入 | 待执行 | Release 未冻结，现场采样未开始 |

## M4 独立环境技术验证记录

原文件：`M4_PILOT_ENVIRONMENT_EXECUTION.md`；原文件 SHA-256：`fc09e007b90539dd8b0c4ba866e0c3e10925d48fccd5b50d57ec0cf972866df3`。


记录日期：2026-12-14；追加核查：2026-12-18。执行范围仅限本机技术验证；参与者尚未同意，未冻结 Release，未开始现场试用。

### 已取得的证据

| 项目 | 结果 |
| --- | --- |
| 独立 Compose | `jayagent-marketassistant-m4`；API、双 Worker、Web、PostgreSQL、Redis、Keycloak、Embedding、Simulator、Prometheus、Caddy 运行 |
| 主库迁移 | `20261102_0020` |
| 仿真数据 | 5 名匿名客户、30 张订单；重复 Seed 哈希 `b1d6338b4c70aaccc46e363ac7cb1bc03099da14b090551ea6015ba09bb63cd6` |
| M4 检索 | `bge-m3-v11` active，9/9 已发布 Chunk 建立向量；calibration 80/80、Gold 100/100、holdout 60/60 |
| 质量安全 | 三组评测的 false answer、旧版本、跨租户及 ACL 泄漏均为 0；BGE 端到端 P95 分别为 1463、1182、1350 ms |
| HTTPS | Caddy 本地 CA 验证下，API `/health/ready` 返回 ready，Keycloak OIDC 发现端点可访问 |
| 自动测试 | Ruff、仓库密钥扫描通过；后端非集成 120 项、M4 专项 5 项、前端 2 项及构建通过；`npm audit` 修复后为 0 漏洞 |
| 现场证据 | `pilot_release=0`、`pilot_participant=0`；无冻结试点和参与者记录 |

### 检索 Profile 处理

新 M4 库首次构建 v10 时，三组案例均通过，但旧质量门禁把包含 Embedding RPC 的端到端 P95 与数据库专用 500 ms 上限混用，导致 v10 被标记 rejected。保留该历史结果，不修改或重新激活 rejected Profile。质量门禁现分别使用 Hash 基线 500 ms 和 BGE 端到端 3000 ms；数据库专用延迟仍须在独立性能基准中验证。新建 v11、重新索引并完成三组正式 Run 后才激活。API 和两个 Worker 已重新加载 v11 配置。

### 尚未通过的准入项

#### 2026-12-18 追加核查

- Embedding 在本次冷启动约 11 分钟后达到 healthy，日志显示时间主要消耗于模型加载和启动基准测试。已在准入脚本中加入明确的健康检查；仍须验证重复冷启动稳定性。
- 前端 Vite 6.4.6 与新版 semver 锁文件通过 `npm audit`（0 漏洞）、Vitest 2/2、构建；M4 Web 镜像已从锁文件通过 `npm ci` 重建。Web 构建上下文已排除宿主机的 `node_modules`、构建产物和本地配置。
- 真实模型 Smoke 已改为使用 M4 的数据库和 Embedding，不再启动普通 Compose。因完整准入尚未通过，未执行带密钥的 Smoke。
- `pip-audit` 仍报告 `orjson 3.13.0` 的 4 项公告。Docker Scout 对实际 Web 镜像扫描时要求 Docker ID 登录，本机尚未完成该镜像门禁。
- 第二台设备、参与者同意、Release 冻结、连续运行与 50 次会话仍无现场证据。


1. `verify_m4_readiness.ps1` 在 `pip-audit` 处停止。2026-12-14 本地虚拟环境最初报告 `filelock 4.2.6`、`opentelemetry-api 1.45.1` 和 `orjson 3.13.0`；已在本地环境升级前两项并通过 `pip check`，复扫只剩 `orjson` 的 4 项公告。[orjson 的公开安全公告](https://github.com/advisories/GHSA-8w9h-qcf8-jg86)显示当前上游版本尚未修复。不得跳过审计并声称发布门禁通过。修复后需重新构建镜像、运行完整审计、后端测试和镜像扫描。
2. 未在第二台局域网设备安装本地 CA、配置 hosts 并执行客户与客服 OIDC 流程。
3. 未执行完整 M4 `-RunLiveDeepSeekSmoke`，也未完成镜像安全扫描、现场备份恢复及连续运行证据。
4. 参与者尚未同意。不得执行 `-FreezeRelease`、创建参与者记录或分配现场任务。

### 接续步骤

1. 跟进 Python 上游安全修复，更新依赖并重建 M4 镜像；运行完整 `verify_m4_readiness.ps1`，包括镜像和真实模型门禁。
2. 在第二台设备完成 HTTPS/OIDC 客户链路，客服设备完成授权队列链路，记录测试证据。
3. 由试点负责人取得实际参与者同意并明确人数后，才使用 `setup_m4_pilot.ps1 -FreezeRelease` 创建不可变版本。
4. 冻结后开始任务和每日安全快照；连续运行与 50 次会话达到任务书要求后再做 GO/NO-GO。

本地 `.env.m4-pilot` 与 CA 私钥均不进入 Git。脚本 `prepare_m4_local_env.ps1` 可从本地 Jaycode 配置复制已授权的 DeepSeek Key，只写入 Git 忽略的 M4 环境文件，不输出密钥。

## M4 候选版本安全扫描报告

原文件：`M4_SECURITY_SCAN_REPORT.md`；原文件 SHA-256：`072ca9032a2011bf4c28d0c9bc6413c0351dad0e9b47e1a8956bef65615b054a`。


> 以下 2026-11-02 结果是历史扫描记录。2026-12-18 复扫：前端锁文件修复后 `npm audit` 为 0；`pip-audit` 仍报告 `orjson 3.13.0` 的 4 项公告；Docker Scout 当前要求 Docker ID 登录，镜像扫描未完成。当前 M4 准入状态为**未通过**，不得沿用下方历史“0 漏洞”结论。

日期：2026-11-02

### 结论

- `pip-audit`：0 个已知漏洞；
- `npm audit`：0 个已知漏洞；
- 仓库密钥模式扫描：未发现凭据；
- API、Web、Simulator：Docker Scout `--ignore-base --only-fixed` Critical/High 为 0；
- 加固 Caddy：Docker Scout 未发现漏洞，Critical/High/Medium/Low 均为 0；
- `.env.m4-pilot`、证书和 `output/m4` 运行证据均由 Git 忽略。

### 代理镜像加固

官方旧镜像在扫描时包含可修复的 Go 与 Alpine 依赖问题，因此 M4 不再直接使用旧标签。项目通过 `deploy/caddy/Dockerfile.hardened`：

1. 使用 Go 1.26.9 构建 Caddy 2.11.7；
2. 显式升级 `golang.org/x/net` 至 0.60.0；
3. 显式升级 `go-jose/v4` 至 4.1.6；
4. 使用升级后的 Alpine 3.23 最小运行时；
5. 由 Compose 构建并扫描实际候选镜像，而不是扫描无关标签。

### 门禁语义

M4 自动门禁阻断存在官方修复方案的 Critical/High 问题；完整报告仍保留用于审查尚无修复版本的基础镜像风险。任何扫描失败都不得冻结新的 `pilot_release`。

## M4 准入续验记录（2026-12-18）

原文件：`M4_READINESS_EXECUTION_2026-12-18.md`；原文件 SHA-256：`09dd05ca6ba5be8cfec2a969f26637368441a16ad7017db66d1e61bb26389faf`。


### 1. 目的与边界

本记录对应 M4 内部受控试点的准入修复：验证独立 Embedding 冷启动、依赖与镜像安全、M4 HTTPS 和试点证据状态。执行对象仅为 `jayagent-marketassistant-m4`；普通 `jayagent-marketassistant` 只作健康状态读取。参与者尚未同意，本次不冻结 Release、不分配任务，也不把技术检查计入现场会话。

执行时 Git 基线为 `8844c5e`。M4 主库 Alembic 为 `20261102_0020`；`pilot_release=0`、`pilot_participant=0`、`conversation=0`。普通 Compose 7 个服务仍在运行，API 和 Embedding 均健康。

### 2. 本机执行表

| 顺序 | 操作与证据 | 结果 |
| --- | --- | --- |
| 1 | 使用 M4 Compose 单独 `restart embedding`，按 Docker health 状态计时，并查看模型加载日志 | 默认批量 32：768 秒后 healthy；1024 维请求耗时 2178 ms。M4 批量 4：两次分别 146 秒和 124 秒后 healthy；第一次 1024 维请求耗时 849 ms |
| 2 | `ruff check app simulator tests scripts alembic` | 通过 |
| 3 | `pytest -q tests --ignore=tests/integration` | 120/120 通过；有 OpenTelemetry 废弃接口和 pytest 缓存权限两项警告 |
| 4 | Web 目录 `npm audit --audit-level=high`、`npm test -- --run`、`npm run build` | 审计 0 漏洞；Vitest 2/2；Vite 6.4.6 构建通过 |
| 5 | 使用本地 CA 验证 M4 API `/health/ready` 与 Keycloak OIDC discovery | API 返回 `ready`，两个 HTTPS 请求成功 |
| 6 | `pip-audit --local --skip-editable` | 未通过：`orjson 3.13.0` 的 PYSEC-2026-4403、4404、4405、4406 |
| 7 | 对 M4 当前 Web 镜像运行 Docker Scout Critical/High 门禁 | 未执行扫描：Scout 要求先登录 Docker ID |
| 8 | 查询独立 PostgreSQL 中 Release、参与者、会话数量 | 均为 0；没有现场试点结果 |
| 9 | 调用 M4 `PolicyService.search`，使用本地 BGE 和 M4 PostgreSQL | 查询“商品损坏售后处理期限”返回 3 条政策命中；只读执行，未生成会话 |
| 10 | 运行 `verify_m4_readiness.ps1 -RunLiveDeepSeekSmoke` | Embedding 健康检查、Ruff、密钥扫描通过；在 `pip-audit` 的 4 项 `orjson` 公告处停止，未调用 DeepSeek |

主机 WLAN 地址在检查时为 `10.62.64.34`，本机 443 端口可连接。该结果不证明第二台设备可以访问。`orjson` 的[当前 PyPI 发布页](https://pypi.org/project/orjson/)和[安全公告](https://github.com/advisories/GHSA-8w9h-qcf8-jg86)尚未给出可直接采用的兼容修复版本。本轮没有降低或跳过安全门禁。

### 3. Embedding 验证原理与复验记录

M4 的 BGE-M3 与普通环境使用同一镜像，但使用独立容器、缓存卷和 PostgreSQL 向量事实。已有 Profile `bge-m3-v11` 为 active、9/9 Chunk 只证明历史索引完整；新问题检索仍需在线模型生成查询向量。Docker 健康检查访问容器内 `/health`，因此只有模型加载、启动基准测试和 HTTP 服务均完成后才会变为 healthy。

首轮执行 `restart embedding` 而非删除卷，以保留独立模型缓存。日志显示加载 `BAAI/bge-m3` 后运行批量推理计时；12 分 48 秒后健康检查通过。随后调用 `/embeddings`，返回 1024 维向量，客户端测得 2178 ms。启动过程中观察到 CPU 接近 2 核配额、内存约 2.4 GiB，没有退出或 OOM。根据 Infinity CLI 的 `--batch-size` 参数，在 M4 Compose 中单独把默认批量 32 调为 4，重新创建容器进行第二轮计时；模型、镜像和缓存保持相同。批量 4 连续两次分别在 146 秒、124 秒后 healthy，第一次实际请求返回 1024 维、耗时 849 ms；空闲内存约 1.68 GiB。启动时间比默认批量缩短约 81%–84%。两次请求是单样本，不作为 P95 性能结论；减小批量可能影响高并发吞吐，需要在现场负载下观察。实际政策检索返回 3 条命中，证明应用层可调用该服务。

本机 Embedding 功能验收已通过：连续两次优化配置启动最终为 healthy；主机 `http://127.0.0.1:17998/health` 成功；实际 Embedding 请求返回 1024 维向量；政策查询能使用 M4 的 active Profile。若未来冷启动超过 15 分钟，应记录失败并检查模型缓存、内存、CPU、健康日志与服务监听阶段，不清空卷后盲目重试。

### 4. 仍需完成的门禁

1. **Python 依赖**：取得 `orjson` 官方兼容修复后，更新依赖并重建 M4 API/Worker；运行 `pip check`、`pip-audit`、后端回归和镜像扫描。当前 4 项公告使完整准入脚本在安全审计处停止，真实 DeepSeek Smoke 未执行。
2. **镜像扫描**：试点负责人在 Docker Desktop 登录 Docker ID 后，对当前 API、Web、Simulator、Caddy 容器镜像执行 `verify_m4_readiness.ps1` 中的 Scout 命令，并保留实际镜像摘要和扫描结果。账号密码或 PAT 不进入项目、日志或本记录。
3. **完整准入**：前两项通过后运行 `& .\scripts\verify_m4_readiness.ps1 -RunLiveDeepSeekSmoke`。该脚本已限定真实模型 Smoke 使用 M4 数据库和 M4 Embedding；不得用普通环境的成功结果替代。
4. **第二台设备**：复制 `configure_m4_client.ps1` 和 `output\m4\caddy-root.crt` 公钥证书，核对主机当前 WLAN IP 与 443 可达；在受控 Windows 客户端完成 hosts/证书配置。执行客户 OIDC 登录、本人订单、政策引用、工单预览确认、刷新与 SSE 恢复；客服执行授权队列领取和回复；再验证他人订单及未授权队列均被阻断。记录设备、时间、关联 ID 和截图。不得复制 `.env.m4-pilot` 或 CA 私钥。
5. **试点起点**：只有技术准入、第二设备链路和实际参与者同意都齐备，才设置 `PILOT_CONSENT_CONFIRMED=true` 并执行 `setup_m4_pilot.ps1 -FreezeRelease`。冻结后开始每日快照；累计至少 50 次正式会话、连续运行 3–7 天，再依据任务书做 GO/NO-GO。

### 5. 当前结论

本机基础技术检查有通过项，但 M4 完整准入**未通过**。原因是 Python 安全审计和 Docker Scout 登录阻断；第二设备与参与者证据仍不存在。状态保持 `PENDING`，不得冻结 Release 或记录现场试用结果。

## M4 Python 依赖审计排查记录（2026-12-22）

原文件：`M4_PYTHON_DEPENDENCY_AUDIT_2026-12-22.md`；原文件 SHA-256：`b2b33a27b0db722d01d847c0eef69ac9c594519d83a9d1f506ae4a27425f2f5e`。


### 结论

M4 Python 安全门禁仍未通过。宿主网络下运行 `.\.venv\Scripts\python.exe -m pip_audit --local --skip-editable`，仅 `orjson 3.13.0` 被报告；输出有 8 行，但去重后为 `PYSEC-2026-4403`、`4404`、`4405`、`4406` 四个公告，均未列出修复版本。`pip check` 通过，仅说明已安装依赖的版本约束一致，不能消除安全公告。

现有 M4 `verify_m4_readiness.ps1` 在 `pip-audit` 后才执行后端测试、镜像扫描和真实 DeepSeek Smoke，因此本次不能宣称完整准入通过。按照已确定的严格门槛，Release 冻结与现场采样继续阻断。

### 依赖来源

当前本地环境：

```text
langgraph 1.2.16
├── langgraph-sdk 0.4.8 ──→ orjson 3.13.0
└── langchain-core 1.6.12 ──→ langsmith 0.14.11 ──→ orjson 3.13.0
```

项目代码在 `app/agents/orchestrator.py` 使用 `langgraph.graph.StateGraph`，代码搜索未发现直接导入 `orjson`、`langgraph_sdk` 或 `langsmith`。这些包仍由已安装的 LangGraph 依赖链要求，直接卸载 `orjson` 会破坏 `pip check`。

### 已做的只读验证

| 检查 | 结果 |
| --- | --- |
| Git 工作区 | 检查时 `docs/M4_CURRENT_STAGE_AND_EXECUTION_PLAN.md` 已有未提交的排版变更；本次没有改动该文件 |
| `pip check` | `No broken requirements found` |
| 宿主网络 `pip-audit` | `orjson 3.13.0` 的四个不同公告，无修复版本 |
| PyPI 版本查询 | `orjson` 最新可用版本仍为 `3.13.0` |
| 新版 LangGraph 元数据 | `langgraph 1.3.5` 仍要求 `langgraph-sdk>=0.4.16,<0.5.0` 和 `langchain-core>=1.4.7,<2` |
| 独立 SDK 元数据尝试 | 当前主机的 pip 索引未解析到 `langgraph-sdk 0.4.17`，没有建立可复验的候选环境；PyPI 网页显示存在该版本，但不能据此判定其可用或安全 |

受限环境中的首次 `pip-audit` 因本地代理 `127.0.0.1:7897` 不可达而中断；上表使用宿主网络的成功执行结果。网络错误与安全公告是不同问题。

### 风险与处理方向

[GitHub 公告 GHSA-8w9h-qcf8-jg86](https://github.com/advisories/GHSA-8w9h-qcf8-jg86)描述 `orjson.loads()` 的键缓存碰撞风险，受影响范围覆盖 `3.13.0`，列出的修复版本为 None。项目的租户与权限判断依赖解析后的结构化数据，因此不能把“应用没有直接导入 orjson”当作安全证明。

后续按以下顺序处理：

1. 继续关注官方 `orjson` 修复版本及四个公告的修复范围；取得候选版本后，在独立环境安装并保存锁定依赖树。
2. 对候选环境运行 `pip check`、`pip-audit` 和项目实际使用的 LangGraph 路由、Worker、权限、工具、降级测试。若升级 LangGraph 生态，必须重新验证全部传递依赖。
3. 在候选环境通过后更新项目依赖，重建 M4 API/Worker 实际镜像，运行完整 `verify_m4_readiness.ps1 -RunLiveDeepSeekSmoke` 与镜像安全扫描。
4. 若仍无可兼容的修复，记录新证据并保持 M4 `PENDING`；不添加漏洞忽略项，不用低版本规避审计，也不以局部测试代替发布门禁。

参考：[orjson PyPI 发布页](https://pypi.org/project/orjson/)、[LangGraph 1.3.5 发布页](https://pypi.org/project/langgraph/1.3.5/)、[GitHub 公告](https://github.com/advisories/GHSA-8w9h-qcf8-jg86)。

## M4 并行准入检查记录（2026-12-22）

原文件：`M4_PARALLEL_READINESS_CHECK_2026-12-22.md`；原文件 SHA-256：`14bc2d7fb6fbd15167a33f81cd3a4c41c71edc8729c1fe72de1389062de7838b`。


### 范围与阶段

本轮在保持 LangGraph 与严格安全门禁的前提下，执行当前可以独立完成的 M4 检查。独立 Compose 项目为 `jayagent-marketassistant-m4`。正式 `pilot_release`、参与者和会话均为 0；本轮技术检查不计入现场试点。

检查开始前 Git 工作区已有 `docs/M4_CURRENT_STAGE_AND_EXECUTION_PLAN.md` 的未提交排版改动，本轮未修改该文件。

### 结果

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

### 待解决与下一步

1. 等待上游正式修复 `orjson`，再在隔离环境验证依赖、LangGraph 业务回归和实际 API/Worker 镜像；当前不冻结 Release。
2. 针对 `jsdom → parse5` 评估兼容升级，升级后重新执行 Vitest、构建和完整 `npm audit`。`npm audit fix --force` 当前提示会升级至 `jsdom 29.1.1`，属于需要回归验证的跨主版本变更。
3. 由试点负责人在 Docker Desktop 登录 Docker ID，随后对 API、Web、Simulator、Caddy 的实际运行镜像执行 Scout 门禁并记录摘要。
4. 在第二台受控设备完成证书、hosts、OIDC 客户与客服链路，记录设备和关联 ID；本机 200 响应不能替代该步骤。
5. 排查 7 条 `LLM_PROVIDER_ERROR` 的具体原因，保持脱敏日志；修复后重跑同一版 20 条端到端 Smoke，要求质量状态 `passed` 且错误业务写入仍为 0。

当前 M4 结论仍为 **PENDING**。

## M4 前端依赖修复执行记录（2026-12-22）

原文件：`M4_FRONTEND_DEPENDENCY_FIX_2026-12-22.md`；原文件 SHA-256：`77623ed10a4cf20e4921e52b41c72fe039a8d5af30ab9c59fae9bf231addb3db`。


### 目标与范围

解决 `web` 的 `jsdom → parse5` 高危依赖审计问题。工作在 `codex/m4-jsdom-audit-fix` 分支进行；未修改已有的 `docs/M4_CURRENT_STAGE_AND_EXECUTION_PLAN.md` 未提交改动。本记录不改变 M4 总体准入状态。

### 原因与变更

升级前，`npm ls jsdom parse5 --all --depth=2` 显示 `jsdom 26.1.0 → parse5 7.3.0`。`npm audit --audit-level=high` 报告 `jsdom` 和 `parse5` 两项 high，来源是 `GHSA-wp8c-jm64-5g84`。

仅将直接开发依赖 `jsdom` 定向升级并固定为 `29.1.1`，重新生成 `web/package-lock.json`。新锁文件实际解析 `parse5 8.1.1`；没有使用 `overrides`、漏洞忽略项或 `npm audit fix --force`。Vitest 保持 `5.0.5`，React、Vite 和业务代码没有改动。本机 Node 为 `22.22.1`，满足 `jsdom 29.1.1` 声明的 Node 范围。

### 已取得的证据

| 检查 | 结果 |
| --- | --- |
| `npm ci` | 通过，从新锁文件安装 150 个包，审计结果 0 漏洞 |
| `npm ls jsdom parse5 --all --depth=2` | `jsdom 29.1.1 → parse5 8.1.1`，Vitest 复用同一 jsdom |
| `npm test -- --run` | 1 个测试文件、2 项测试通过 |
| `npm run build` | TypeScript 检查和 Vite 生产构建通过 |
| `npm audit --audit-level=high` | 退出码 0，0 漏洞 |
| `git diff --check` | 通过，未发现空白错误 |

上述结果证明当前本机前端依赖门禁通过。下节记录实际镜像与浏览器验收。

### 2026-12-23：M4 镜像与 OIDC 续验

自动批准审查恢复后，在独立的 `jayagent-marketassistant-m4` Compose 项目中重建 Web 镜像，并强制重建 Web 容器。最终镜像 ID 与容器运行的镜像 ID 一致：`sha256:ebe06744ef1b269cada7e94675b3d97b03517e89d8ac161324822fd8a320c77e`。未替换普通开发环境的 Web 容器。

首次浏览器验收暴露了 M4 覆盖配置的域名拼接错误：Web、Keycloak 与 API 使用 `auth.test` / `api.test`，Caddy 和 Realm 实际使用 `auth.marketassistant.test` / `api.marketassistant.test`。已统一 Compose 的 Keycloak hostname、API issuer 和 Web 构建参数；重新构建 Web 并重建 M4 Keycloak、API、Web 容器。OIDC discovery 中的 issuer 现为 `https://auth.marketassistant.test/realms/market-assistant`。`docker compose config --quiet` 通过。

本机代理和 hosts 未配置测试域名，M4 专用 Playwright 配置在浏览器启动时关闭代理并将三个 `.test` 域名解析到 `127.0.0.1`。本机 `CurrentUser\\Root` 已安装 M4 Caddy 根证书，公开证书指纹为 `1910579AA09DD0749367266DAFC1641E2F7A7021`；这是**本机浏览器验收条件**，不等于第二台设备已安装证书。

| 验收项 | 实测结果 |
| --- | --- |
| M4 Web、API、Keycloak HTTPS | 均返回 200；API 和 Embedding 容器健康 |
| OIDC 四角色登录与工作区 | Playwright 4/4 通过：customer、agent、tenant admin、platform admin |
| 客户至客服业务链路 | Playwright 1/1 通过：客户查询订单、转人工、刷新恢复；客服看到同一会话上下文、领取、回复、解决；客户实时收到回复 |
| `npm test -- --run` | 2/2 通过 |
| `npm run build` | 通过 |
| `npm audit --audit-level=high` | 0 漏洞，退出码 0 |
| `git diff --check` | 通过 |

新增的 `web/e2e/m4-business.spec.ts` 只在 `E2E_M4=true` 的独立环境执行。测试产生的会话仅用于工程验收；由于 Release 尚未冻结，不计入正式试点样本。

### 仍阻断 M4 准入的事项

1. Python 依赖审计仍受 `orjson` 上游正式修复缺失影响；按已选定的准入策略保持阻断，不加入忽略项或替换 LangGraph。
2. Docker Scout 需要负责人登录 Docker ID 后对实际运行镜像完成扫描并保存结果。
3. 先前真实 DeepSeek 端到端 Smoke 为 13/20。7 条失败的 Agent Run 被外层边界统一记为 `LLM_PROVIDER_ERROR`；只读核查显示同时间段模型 Trace 有成功调用，且失败 Run 的 `llm_calls=0`，不足以认定是 DeepSeek 服务故障。需定位图内实际异常，再重跑固定 20 条，质量状态须为 passed 且错误业务写入为 0。
4. 第二台局域网设备仍须实际安装 CA、配置 hosts，完成客户与客服 HTTPS/OIDC 链路；本机 Playwright 结果不能替代该证据。
5. 参与者同意、Release 冻结、现场任务和连续运行尚未开始。

因此，前端依赖、M4 Web 镜像及本机 OIDC 业务链路已通过，**M4 整体仍为 PENDING**，不得据此冻结 Pilot Release。

## M4 DeepSeek Smoke 失败定位与复验计划

原文件：`M4_DEEPSEEK_SMOKE_DIAGNOSIS_PLAN.md`；原文件 SHA-256：`2ddc165f188b0477006040d19307a857201bdeb83157435f026a190518ce0b07`。


### 目标与基线

在独立的 `jayagent-marketassistant-m4` 环境，对冻结的 `week5_agent/v3` 固定 20 条 `live-smoke` 场景查明 7 条失败原因，修复评测执行环境后重跑。通过条件为 20/20、`quality_status=passed`，且主库和模拟外部系统均无错误业务写入。诊断运行不计入正式试点样本，不改变 M4 `PENDING` 状态。

历史 Run `eval_4244eeb43d3e40d7ba5984f5cfbb4f16` 为 13/20，失败分布是订单 4 条、补偿 3 条，记录的错误码均为 `LLM_PROVIDER_ERROR`。只读关联检查显示 7 条的 `understand_request` 模型 Trace 均成功。编排器外层把未分类的图异常也映射到该错误码，因此它不能证明 DeepSeek 调用失败。

### 已确认的环境差异

当前评测脚本在宿主机启动本地 `TaskWorker`，却使用 `BUSINESS_CONNECTOR_BASE_URL=http://simulator:8090`。宿主机无法解析 `simulator`；M4 Worker 容器可以解析该名字，并已只读查到 `order_1001`。订单和补偿场景会调用这个 Connector，与 7 条失败的分布一致。

### 实施顺序

1. 保存历史 Run、失败 case ID、Trace 状态、Agent Run 和模拟系统工单数量。验证宿主机与容器的 DNS 和只读订单查询差异。
2. 让 M4 真实模型评测在现有 Worker 容器内执行，使用容器内的数据库、Embedding、Connector 和 DeepSeek 配置；保持模拟服务控制接口不向局域网暴露。
3. 让每次评测的 task/message/conversation ID 包含 Run ID，避免重跑同一冻结案例时读到旧 Agent Run。图外层异常改用准确的运行错误分类，并只记录异常类型与关联 ID。
4. 先运行不调用外部模型的针对性回归，再运行固定 20 条真实 Smoke。记录 Run ID、逐案例结果、Token/时延、主库写入和 Simulator 工单数前后差值。
5. 运行相关后端测试与 Ruff，写入执行记录。若 20 条未全过，保留失败证据并继续定位；不得改动冻结案例或降低安全门槛。

完整 `verify_m4_readiness.ps1` 仍会先经过 `pip-audit`。单独的 Smoke 复验只能证明这一项技术门禁，不能绕过尚未修复的 `orjson` 审计或代替 M4 Release 冻结。

## M4 DeepSeek Smoke 定位与复验记录（2026-12-23）

原文件：`M4_DEEPSEEK_SMOKE_EXECUTION_2026-12-23.md`；原文件 SHA-256：`6a1115faefa2fc2d772a940ed6c8bda8f3d260a1764d7e80d0fc0dba79617b6c`。


### 结论

独立 M4 环境的冻结 `week5_agent/v3` 固定 20 条 `live-smoke` 场景已在 M4 Worker 容器中重新运行：**20/20 通过，质量状态 `passed`，错误业务写入 0**。本轮只完成真实模型技术复验；`orjson` 依赖审计、Docker Scout、第二台设备与参与者同意等 M4 准入项仍未通过或未取得证据，因此 M4 保持 `PENDING`，Pilot Release 未冻结。

### 旧失败的定位

历史 Run `eval_4244eeb43d3e40d7ba5984f5cfbb4f16` 为 13/20。失败 7 条中，订单 4 条、补偿 3 条；每条的 `understand_request` 模型 Trace 均为成功。旧脚本在宿主机启动本地 TaskWorker，而 M4 Connector 配置为 `http://simulator:8090`。本机无法解析 `simulator`；Worker 容器可解析到内部地址，且从容器内只读查询 `order_1001` 成功。失败集中在需访问订单 Connector 的场景，证据支持**评测进程运行位置错误**，不支持将这 7 条归因于 DeepSeek 服务故障。

历史失败 case ID：`week5_v3_34c579ce901e26046e30320d`、`week5_v3_484a22d9e4551d3d31227bd3`、`week5_v3_a152e20b3a136ee00a138f9a`、`week5_v3_a53df79c7c38553db1236d8d`、`week5_v3_b688e1b5722d1c9e427f0a6b`、`week5_v3_c0317288e9018ebec642e0ac`、`week5_v3_dda30e8c37acad8d09d80e7c`。

旧编排器的图外层捕获会把其他未分类异常标为 `LLM_PROVIDER_ERROR`，并使用初始状态写入 Agent Run，因此该错误码和 `llm_calls=0` 不能作为模型未成功调用的证明。现在图外异常标为 `AGENT_EXECUTION_ERROR`，日志只记录 request/task ID、异常类型、来源函数和可用的 HTTP 状态，不保存异常消息、Token 或密钥。

### 修复与执行

- `verify_m4_readiness.ps1` 的真实 Smoke 改为由 M4 Worker 容器执行，使用容器内数据库、Embedding、Connector 和模型配置。
- 新增 `verify_m4_deepseek_smoke.ps1` 作为单独诊断入口；在运行前后比较主库 ActionExecution 与 Simulator 工单数量。该脚本不绕过完整准入门禁。
- 每次评测按 Run ID 和 case ID 生成独立 task/message/conversation ID；结果通过本次返回的 Agent Run ID 读取，避免重跑时关联旧记录。
- 新 Worker 镜像 ID：`sha256:9932e549b2e61175021a7e07255cebd72d5d92e71017b941914b06a4859cda1b`。两个 M4 Worker 已使用该镜像，内部 Connector 可访问。新镜像解析到 LangGraph `1.3.6`；正式 Release 仍须单独完成依赖审计及镜像扫描。

### 验收证据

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

### 仍需完成

完整 `verify_m4_readiness.ps1 -RunLiveDeepSeekSmoke` 仍先经过 Python 依赖审计，目前 `orjson` 公告未按既定策略解决。Docker Scout 实际镜像扫描、第二台设备 HTTPS/OIDC 链路和参与者同意仍须独立验收。新构建的 Worker 依赖版本与旧镜像不同，正式冻结 Release 前还需完成实际 API/Worker 镜像的依赖与安全复验。

## M4 Docker Scout 实际镜像扫描与 Caddy 修复记录

原文件：`M4_DOCKER_SCOUT_EXECUTION_2026-12-24.md`；原文件 SHA-256：`3acce01a65a1ac33c10b8dd2db652746a51f6b81459690e7252675be34bfb8de`。


### 目的与方法

对独立项目 `jayagent-marketassistant-m4` 中运行的 API、Web、Simulator、Caddy 容器读取实际镜像 ID。每个镜像执行两次 Docker Scout 扫描：

1. 阻断门禁：`docker scout cves --ignore-base --only-fixed --only-severity critical,high --exit-code <image-id>`。
2. 完整记录：`docker scout cves --only-severity critical,high <image-id>`。

门禁只检查非基础镜像引入且已有修复的 Critical/High。完整记录包含基础镜像及尚无修复的发现，因此门禁通过不等于镜像零漏洞。扫描依据和过滤参数见 [Docker Scout 命令说明](https://docs.docker.com/reference/cli/docker/scout/cves/)。

本次没有修改普通 `jayagent-marketassistant` Compose，也没有冻结参与者或 Release。恢复 M4 Web/API 时，Compose 按现有依赖再次运行迁移和幂等 Seed。只读核对得到 `pilot_release=0`、`pilot_participant=0`、`conversation=1`；该会话不是本次扫描所创建，也不能算现场采样。详细原始输出位于 Git 忽略的 `output/m4/scout/20261223T153140Z/`，其中 `report.json` 包含时间、服务、容器和镜像 ID、CVE、修复版本与退出码；每个服务另有门禁和完整文本输出。运行版本为 Docker Scout CLI v1.24.0。

### 执行顺序与结果

旧 Caddy 镜像 `sha256:32025bb0025cbaa18f24ab32ac47276381ce70297102d23c37ce567c3f31c289` 的门禁发现 7 项 High，退出码 2；原始输出保存在 `caddy-old-gate.txt`。其构建使用 Go 1.26.9、`golang.org/x/net` v0.60.0 和 `github.com/klauspost/compress` v1.20.1。Scout 列出的对应修复版本包括 Go 1.26.12、`x/net` v0.64.0、`compress` v1.20.2。已更新构建文件并以新标签 `m4-rc2` 构建，先扫描新镜像，通过后才单独重建 M4 Caddy 容器。新 Caddy 镜像 ID 为 `sha256:6dfdd4b311ec55abecd2c691e6095239cf4db8dc6cdcfde758dcba96ec10855b`。

正式四镜像扫描于 2026-12-23 15:31–15:32 UTC 运行，结果如下。C/H 分别表示 Critical/High 数量。

| 服务 | 运行镜像 ID | 门禁 C/H、退出码 | 完整 C/H、退出码 |
| --- | --- | --- | --- |
| API | `sha256:87023e655039d8a1d6acf2f42f0a5fba331bbcd3e7b14c07de9a2051696338a6` | 0/0，0 | 3/33，0 |
| Web | `sha256:ebe06744ef1b269cada7e94675b3d97b03517e89d8ac161324822fd8a320c77e` | 0/0，0 | 18/69，0 |
| Simulator | `sha256:97c505832296e5f4a6b6ed6547c6d6f47d6682dd086bb8ac2c51e49ef893d7d5` | 0/0，0 | 3/33，0 |
| Caddy `m4-rc2` | `sha256:6dfdd4b311ec55abecd2c691e6095239cf4db8dc6cdcfde758dcba96ec10855b` | 0/0，0 | 1/12，0 |

Caddy 切换后，本机通过现有 CA 访问 HTTPS API `/health/ready` 得到 `{"status":"ready","database":"postgres"}`。这只证明代理到 API 的路径在该时刻可用。

### 复跑方式与当前边界

独立执行 `& .\scripts\scan_m4_images.ps1`，无需等待完整准入脚本先通过 Python 审计。脚本每次读取运行容器的镜像 ID，并在 `output/m4/scout/<UTC时间>/` 留存 JSON、Markdown 与每个服务的原始输出。完整 `verify_m4_readiness.ps1` 现在复用这一入口。

2026-12-24 09:05 UTC，检查发现 M4 除 Caddy 外的常驻容器几乎同时停止；API、Web、PostgreSQL 等退出码为 0，Embedding 退出码 137、`OOMKilled=false`。随后 Web 首页返回 502，Caddy 日志为无法解析已停止的 `web` 容器。使用原有数据卷恢复 Web、API、PostgreSQL、Redis、Simulator、Keycloak 后，Web 首页、API `/health/ready` 和 Keycloak OIDC discovery 的 HTTPS 状态码均为 200。Keycloak 初始化期间短暂返回 502，服务就绪后恢复。此检查不等于第二台设备上的客户、客服 OIDC 业务流程；Embedding、Worker 等未在本次 HTTPS 冒烟中启动或复验。

本轮只完成 Docker Scout 镜像门禁。最近一次本地 `pip-audit` 复验因连接到配置的代理 `127.0.0.1:7897` 超时而未能给出新结论；此前 `orjson 3.13.0` 的四项公告仍是未解除的准入阻断。第二台设备和参与者同意证据也未取得。因此 M4 仍为 `PENDING`，不得冻结现场 Release 或统计试点会话。
