# M4 准入续验记录（2026-12-18）

## 1. 目的与边界

本记录对应 M4 内部受控试点的准入修复：验证独立 Embedding 冷启动、依赖与镜像安全、M4 HTTPS 和试点证据状态。执行对象仅为 `jayagent-marketassistant-m4`；普通 `jayagent-marketassistant` 只作健康状态读取。参与者尚未同意，本次不冻结 Release、不分配任务，也不把技术检查计入现场会话。

执行时 Git 基线为 `8844c5e`。M4 主库 Alembic 为 `20261102_0020`；`pilot_release=0`、`pilot_participant=0`、`conversation=0`。普通 Compose 7 个服务仍在运行，API 和 Embedding 均健康。

## 2. 本机执行表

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

## 3. Embedding 验证原理与复验记录

M4 的 BGE-M3 与普通环境使用同一镜像，但使用独立容器、缓存卷和 PostgreSQL 向量事实。已有 Profile `bge-m3-v11` 为 active、9/9 Chunk 只证明历史索引完整；新问题检索仍需在线模型生成查询向量。Docker 健康检查访问容器内 `/health`，因此只有模型加载、启动基准测试和 HTTP 服务均完成后才会变为 healthy。

首轮执行 `restart embedding` 而非删除卷，以保留独立模型缓存。日志显示加载 `BAAI/bge-m3` 后运行批量推理计时；12 分 48 秒后健康检查通过。随后调用 `/embeddings`，返回 1024 维向量，客户端测得 2178 ms。启动过程中观察到 CPU 接近 2 核配额、内存约 2.4 GiB，没有退出或 OOM。根据 Infinity CLI 的 `--batch-size` 参数，在 M4 Compose 中单独把默认批量 32 调为 4，重新创建容器进行第二轮计时；模型、镜像和缓存保持相同。批量 4 连续两次分别在 146 秒、124 秒后 healthy，第一次实际请求返回 1024 维、耗时 849 ms；空闲内存约 1.68 GiB。启动时间比默认批量缩短约 81%–84%。两次请求是单样本，不作为 P95 性能结论；减小批量可能影响高并发吞吐，需要在现场负载下观察。实际政策检索返回 3 条命中，证明应用层可调用该服务。

本机 Embedding 功能验收已通过：连续两次优化配置启动最终为 healthy；主机 `http://127.0.0.1:17998/health` 成功；实际 Embedding 请求返回 1024 维向量；政策查询能使用 M4 的 active Profile。若未来冷启动超过 15 分钟，应记录失败并检查模型缓存、内存、CPU、健康日志与服务监听阶段，不清空卷后盲目重试。

## 4. 仍需完成的门禁

1. **Python 依赖**：取得 `orjson` 官方兼容修复后，更新依赖并重建 M4 API/Worker；运行 `pip check`、`pip-audit`、后端回归和镜像扫描。当前 4 项公告使完整准入脚本在安全审计处停止，真实 DeepSeek Smoke 未执行。
2. **镜像扫描**：试点负责人在 Docker Desktop 登录 Docker ID 后，对当前 API、Web、Simulator、Caddy 容器镜像执行 `verify_m4_readiness.ps1` 中的 Scout 命令，并保留实际镜像摘要和扫描结果。账号密码或 PAT 不进入项目、日志或本记录。
3. **完整准入**：前两项通过后运行 `& .\scripts\verify_m4_readiness.ps1 -RunLiveDeepSeekSmoke`。该脚本已限定真实模型 Smoke 使用 M4 数据库和 M4 Embedding；不得用普通环境的成功结果替代。
4. **第二台设备**：复制 `configure_m4_client.ps1` 和 `output\m4\caddy-root.crt` 公钥证书，核对主机当前 WLAN IP 与 443 可达；在受控 Windows 客户端完成 hosts/证书配置。执行客户 OIDC 登录、本人订单、政策引用、工单预览确认、刷新与 SSE 恢复；客服执行授权队列领取和回复；再验证他人订单及未授权队列均被阻断。记录设备、时间、关联 ID 和截图。不得复制 `.env.m4-pilot` 或 CA 私钥。
5. **试点起点**：只有技术准入、第二设备链路和实际参与者同意都齐备，才设置 `PILOT_CONSENT_CONFIRMED=true` 并执行 `setup_m4_pilot.ps1 -FreezeRelease`。冻结后开始每日快照；累计至少 50 次正式会话、连续运行 3–7 天，再依据任务书做 GO/NO-GO。

## 5. 当前结论

本机基础技术检查有通过项，但 M4 完整准入**未通过**。原因是 Python 安全审计和 Docker Scout 登录阻断；第二设备与参与者证据仍不存在。状态保持 `PENDING`，不得冻结 Release 或记录现场试用结果。
