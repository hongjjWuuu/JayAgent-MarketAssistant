# M4 Python 依赖审计排查记录（2026-12-22）

## 结论

M4 Python 安全门禁仍未通过。宿主网络下运行 `.\.venv\Scripts\python.exe -m pip_audit --local --skip-editable`，仅 `orjson 3.13.0` 被报告；输出有 8 行，但去重后为 `PYSEC-2026-4403`、`4404`、`4405`、`4406` 四个公告，均未列出修复版本。`pip check` 通过，仅说明已安装依赖的版本约束一致，不能消除安全公告。

现有 M4 `verify_m4_readiness.ps1` 在 `pip-audit` 后才执行后端测试、镜像扫描和真实 DeepSeek Smoke，因此本次不能宣称完整准入通过。按照已确定的严格门槛，Release 冻结与现场采样继续阻断。

## 依赖来源

当前本地环境：

```text
langgraph 1.2.16
├── langgraph-sdk 0.4.8 ──→ orjson 3.13.0
└── langchain-core 1.6.12 ──→ langsmith 0.14.11 ──→ orjson 3.13.0
```

项目代码在 `app/agents/orchestrator.py` 使用 `langgraph.graph.StateGraph`，代码搜索未发现直接导入 `orjson`、`langgraph_sdk` 或 `langsmith`。这些包仍由已安装的 LangGraph 依赖链要求，直接卸载 `orjson` 会破坏 `pip check`。

## 已做的只读验证

| 检查 | 结果 |
| --- | --- |
| Git 工作区 | 检查时 `docs/M4_CURRENT_STAGE_AND_EXECUTION_PLAN.md` 已有未提交的排版变更；本次没有改动该文件 |
| `pip check` | `No broken requirements found` |
| 宿主网络 `pip-audit` | `orjson 3.13.0` 的四个不同公告，无修复版本 |
| PyPI 版本查询 | `orjson` 最新可用版本仍为 `3.13.0` |
| 新版 LangGraph 元数据 | `langgraph 1.3.5` 仍要求 `langgraph-sdk>=0.4.16,<0.5.0` 和 `langchain-core>=1.4.7,<2` |
| 独立 SDK 元数据尝试 | 当前主机的 pip 索引未解析到 `langgraph-sdk 0.4.17`，没有建立可复验的候选环境；PyPI 网页显示存在该版本，但不能据此判定其可用或安全 |

受限环境中的首次 `pip-audit` 因本地代理 `127.0.0.1:7897` 不可达而中断；上表使用宿主网络的成功执行结果。网络错误与安全公告是不同问题。

## 风险与处理方向

[GitHub 公告 GHSA-8w9h-qcf8-jg86](https://github.com/advisories/GHSA-8w9h-qcf8-jg86)描述 `orjson.loads()` 的键缓存碰撞风险，受影响范围覆盖 `3.13.0`，列出的修复版本为 None。项目的租户与权限判断依赖解析后的结构化数据，因此不能把“应用没有直接导入 orjson”当作安全证明。

后续按以下顺序处理：

1. 继续关注官方 `orjson` 修复版本及四个公告的修复范围；取得候选版本后，在独立环境安装并保存锁定依赖树。
2. 对候选环境运行 `pip check`、`pip-audit` 和项目实际使用的 LangGraph 路由、Worker、权限、工具、降级测试。若升级 LangGraph 生态，必须重新验证全部传递依赖。
3. 在候选环境通过后更新项目依赖，重建 M4 API/Worker 实际镜像，运行完整 `verify_m4_readiness.ps1 -RunLiveDeepSeekSmoke` 与镜像安全扫描。
4. 若仍无可兼容的修复，记录新证据并保持 M4 `PENDING`；不添加漏洞忽略项，不用低版本规避审计，也不以局部测试代替发布门禁。

参考：[orjson PyPI 发布页](https://pypi.org/project/orjson/)、[LangGraph 1.3.5 发布页](https://pypi.org/project/langgraph/1.3.5/)、[GitHub 公告](https://github.com/advisories/GHSA-8w9h-qcf8-jg86)。
