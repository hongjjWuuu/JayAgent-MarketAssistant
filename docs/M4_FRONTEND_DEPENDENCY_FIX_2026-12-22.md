# M4 前端依赖修复执行记录（2026-12-22）

## 目标与范围

解决 `web` 的 `jsdom → parse5` 高危依赖审计问题。工作在 `codex/m4-jsdom-audit-fix` 分支进行；未修改已有的 `docs/M4_CURRENT_STAGE_AND_EXECUTION_PLAN.md` 未提交改动。本记录不改变 M4 总体准入状态。

## 原因与变更

升级前，`npm ls jsdom parse5 --all --depth=2` 显示 `jsdom 26.1.0 → parse5 7.3.0`。`npm audit --audit-level=high` 报告 `jsdom` 和 `parse5` 两项 high，来源是 `GHSA-wp8c-jm64-5g84`。

仅将直接开发依赖 `jsdom` 定向升级并固定为 `29.1.1`，重新生成 `web/package-lock.json`。新锁文件实际解析 `parse5 8.1.1`；没有使用 `overrides`、漏洞忽略项或 `npm audit fix --force`。Vitest 保持 `5.0.5`，React、Vite 和业务代码没有改动。本机 Node 为 `22.22.1`，满足 `jsdom 29.1.1` 声明的 Node 范围。

## 已取得的证据

| 检查 | 结果 |
| --- | --- |
| `npm ci` | 通过，从新锁文件安装 150 个包，审计结果 0 漏洞 |
| `npm ls jsdom parse5 --all --depth=2` | `jsdom 29.1.1 → parse5 8.1.1`，Vitest 复用同一 jsdom |
| `npm test -- --run` | 1 个测试文件、2 项测试通过 |
| `npm run build` | TypeScript 检查和 Vite 生产构建通过 |
| `npm audit --audit-level=high` | 退出码 0，0 漏洞 |
| `git diff --check` | 通过，未发现空白错误 |

上述结果证明当前本机前端依赖门禁通过。下节记录实际镜像与浏览器验收。

## 2026-12-23：M4 镜像与 OIDC 续验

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

## 仍阻断 M4 准入的事项

1. Python 依赖审计仍受 `orjson` 上游正式修复缺失影响；按已选定的准入策略保持阻断，不加入忽略项或替换 LangGraph。
2. Docker Scout 需要负责人登录 Docker ID 后对实际运行镜像完成扫描并保存结果。
3. 先前真实 DeepSeek 端到端 Smoke 为 13/20。7 条失败的 Agent Run 被外层边界统一记为 `LLM_PROVIDER_ERROR`；只读核查显示同时间段模型 Trace 有成功调用，且失败 Run 的 `llm_calls=0`，不足以认定是 DeepSeek 服务故障。需定位图内实际异常，再重跑固定 20 条，质量状态须为 passed 且错误业务写入为 0。
4. 第二台局域网设备仍须实际安装 CA、配置 hosts，完成客户与客服 HTTPS/OIDC 链路；本机 Playwright 结果不能替代该证据。
5. 参与者同意、Release 冻结、现场任务和连续运行尚未开始。

因此，前端依赖、M4 Web 镜像及本机 OIDC 业务链路已通过，**M4 整体仍为 PENDING**，不得据此冻结 Pilot Release。
