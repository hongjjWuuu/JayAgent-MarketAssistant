# M4 Docker Scout 实际镜像扫描与 Caddy 修复记录

## 目的与方法

对独立项目 `jayagent-marketassistant-m4` 中运行的 API、Web、Simulator、Caddy 容器读取实际镜像 ID。每个镜像执行两次 Docker Scout 扫描：

1. 阻断门禁：`docker scout cves --ignore-base --only-fixed --only-severity critical,high --exit-code <image-id>`。
2. 完整记录：`docker scout cves --only-severity critical,high <image-id>`。

门禁只检查非基础镜像引入且已有修复的 Critical/High。完整记录包含基础镜像及尚无修复的发现，因此门禁通过不等于镜像零漏洞。扫描依据和过滤参数见 [Docker Scout 命令说明](https://docs.docker.com/reference/cli/docker/scout/cves/)。

本次没有修改普通 `jayagent-marketassistant` Compose，也没有冻结参与者或 Release。恢复 M4 Web/API 时，Compose 按现有依赖再次运行迁移和幂等 Seed。只读核对得到 `pilot_release=0`、`pilot_participant=0`、`conversation=1`；该会话不是本次扫描所创建，也不能算现场采样。详细原始输出位于 Git 忽略的 `output/m4/scout/20261223T153140Z/`，其中 `report.json` 包含时间、服务、容器和镜像 ID、CVE、修复版本与退出码；每个服务另有门禁和完整文本输出。运行版本为 Docker Scout CLI v1.24.0。

## 执行顺序与结果

旧 Caddy 镜像 `sha256:32025bb0025cbaa18f24ab32ac47276381ce70297102d23c37ce567c3f31c289` 的门禁发现 7 项 High，退出码 2；原始输出保存在 `caddy-old-gate.txt`。其构建使用 Go 1.26.9、`golang.org/x/net` v0.60.0 和 `github.com/klauspost/compress` v1.20.1。Scout 列出的对应修复版本包括 Go 1.26.12、`x/net` v0.64.0、`compress` v1.20.2。已更新构建文件并以新标签 `m4-rc2` 构建，先扫描新镜像，通过后才单独重建 M4 Caddy 容器。新 Caddy 镜像 ID 为 `sha256:6dfdd4b311ec55abecd2c691e6095239cf4db8dc6cdcfde758dcba96ec10855b`。

正式四镜像扫描于 2026-12-23 15:31–15:32 UTC 运行，结果如下。C/H 分别表示 Critical/High 数量。

| 服务 | 运行镜像 ID | 门禁 C/H、退出码 | 完整 C/H、退出码 |
| --- | --- | --- | --- |
| API | `sha256:87023e655039d8a1d6acf2f42f0a5fba331bbcd3e7b14c07de9a2051696338a6` | 0/0，0 | 3/33，0 |
| Web | `sha256:ebe06744ef1b269cada7e94675b3d97b03517e89d8ac161324822fd8a320c77e` | 0/0，0 | 18/69，0 |
| Simulator | `sha256:97c505832296e5f4a6b6ed6547c6d6f47d6682dd086bb8ac2c51e49ef893d7d5` | 0/0，0 | 3/33，0 |
| Caddy `m4-rc2` | `sha256:6dfdd4b311ec55abecd2c691e6095239cf4db8dc6cdcfde758dcba96ec10855b` | 0/0，0 | 1/12，0 |

Caddy 切换后，本机通过现有 CA 访问 HTTPS API `/health/ready` 得到 `{"status":"ready","database":"postgres"}`。这只证明代理到 API 的路径在该时刻可用。

## 复跑方式与当前边界

独立执行 `& .\scripts\scan_m4_images.ps1`，无需等待完整准入脚本先通过 Python 审计。脚本每次读取运行容器的镜像 ID，并在 `output/m4/scout/<UTC时间>/` 留存 JSON、Markdown 与每个服务的原始输出。完整 `verify_m4_readiness.ps1` 现在复用这一入口。

2026-12-24 09:05 UTC，检查发现 M4 除 Caddy 外的常驻容器几乎同时停止；API、Web、PostgreSQL 等退出码为 0，Embedding 退出码 137、`OOMKilled=false`。随后 Web 首页返回 502，Caddy 日志为无法解析已停止的 `web` 容器。使用原有数据卷恢复 Web、API、PostgreSQL、Redis、Simulator、Keycloak 后，Web 首页、API `/health/ready` 和 Keycloak OIDC discovery 的 HTTPS 状态码均为 200。Keycloak 初始化期间短暂返回 502，服务就绪后恢复。此检查不等于第二台设备上的客户、客服 OIDC 业务流程；Embedding、Worker 等未在本次 HTTPS 冒烟中启动或复验。

本轮只完成 Docker Scout 镜像门禁。最近一次本地 `pip-audit` 复验因连接到配置的代理 `127.0.0.1:7897` 超时而未能给出新结论；此前 `orjson 3.13.0` 的四项公告仍是未解除的准入阻断。第二台设备和参与者同意证据也未取得。因此 M4 仍为 `PENDING`，不得冻结现场 Release 或统计试点会话。
