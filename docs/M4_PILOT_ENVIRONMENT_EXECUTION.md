# M4 独立环境技术验证记录

记录日期：2026-12-14；追加核查：2026-12-18。执行范围仅限本机技术验证；参与者尚未同意，未冻结 Release，未开始现场试用。

## 已取得的证据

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

## 检索 Profile 处理

新 M4 库首次构建 v10 时，三组案例均通过，但旧质量门禁把包含 Embedding RPC 的端到端 P95 与数据库专用 500 ms 上限混用，导致 v10 被标记 rejected。保留该历史结果，不修改或重新激活 rejected Profile。质量门禁现分别使用 Hash 基线 500 ms 和 BGE 端到端 3000 ms；数据库专用延迟仍须在独立性能基准中验证。新建 v11、重新索引并完成三组正式 Run 后才激活。API 和两个 Worker 已重新加载 v11 配置。

## 尚未通过的准入项

### 2026-12-18 追加核查

- Embedding 在本次冷启动约 11 分钟后达到 healthy，日志显示时间主要消耗于模型加载和启动基准测试。已在准入脚本中加入明确的健康检查；仍须验证重复冷启动稳定性。
- 前端 Vite 6.4.6 与新版 semver 锁文件通过 `npm audit`（0 漏洞）、Vitest 2/2、构建；M4 Web 镜像已从锁文件通过 `npm ci` 重建。Web 构建上下文已排除宿主机的 `node_modules`、构建产物和本地配置。
- 真实模型 Smoke 已改为使用 M4 的数据库和 Embedding，不再启动普通 Compose。因完整准入尚未通过，未执行带密钥的 Smoke。
- `pip-audit` 仍报告 `orjson 3.13.0` 的 4 项公告。Docker Scout 对实际 Web 镜像扫描时要求 Docker ID 登录，本机尚未完成该镜像门禁。
- 第二台设备、参与者同意、Release 冻结、连续运行与 50 次会话仍无现场证据。


1. `verify_m4_readiness.ps1` 在 `pip-audit` 处停止。2026-12-14 本地虚拟环境最初报告 `filelock 4.2.6`、`opentelemetry-api 1.45.1` 和 `orjson 3.13.0`；已在本地环境升级前两项并通过 `pip check`，复扫只剩 `orjson` 的 4 项公告。[orjson 的公开安全公告](https://github.com/advisories/GHSA-8w9h-qcf8-jg86)显示当前上游版本尚未修复。不得跳过审计并声称发布门禁通过。修复后需重新构建镜像、运行完整审计、后端测试和镜像扫描。
2. 未在第二台局域网设备安装本地 CA、配置 hosts 并执行客户与客服 OIDC 流程。
3. 未执行完整 M4 `-RunLiveDeepSeekSmoke`，也未完成镜像安全扫描、现场备份恢复及连续运行证据。
4. 参与者尚未同意。不得执行 `-FreezeRelease`、创建参与者记录或分配现场任务。

## 接续步骤

1. 跟进 Python 上游安全修复，更新依赖并重建 M4 镜像；运行完整 `verify_m4_readiness.ps1`，包括镜像和真实模型门禁。
2. 在第二台设备完成 HTTPS/OIDC 客户链路，客服设备完成授权队列链路，记录测试证据。
3. 由试点负责人取得实际参与者同意并明确人数后，才使用 `setup_m4_pilot.ps1 -FreezeRelease` 创建不可变版本。
4. 冻结后开始任务和每日安全快照；连续运行与 50 次会话达到任务书要求后再做 GO/NO-GO。

本地 `.env.m4-pilot` 与 CA 私钥均不进入 Git。脚本 `prepare_m4_local_env.ps1` 可从本地 Jaycode 配置复制已授权的 DeepSeek Key，只写入 Git 忽略的 M4 环境文件，不输出密钥。
