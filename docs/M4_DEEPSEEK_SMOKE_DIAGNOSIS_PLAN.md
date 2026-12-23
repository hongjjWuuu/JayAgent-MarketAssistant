# M4 DeepSeek Smoke 失败定位与复验计划

## 目标与基线

在独立的 `jayagent-marketassistant-m4` 环境，对冻结的 `week5_agent/v3` 固定 20 条 `live-smoke` 场景查明 7 条失败原因，修复评测执行环境后重跑。通过条件为 20/20、`quality_status=passed`，且主库和模拟外部系统均无错误业务写入。诊断运行不计入正式试点样本，不改变 M4 `PENDING` 状态。

历史 Run `eval_4244eeb43d3e40d7ba5984f5cfbb4f16` 为 13/20，失败分布是订单 4 条、补偿 3 条，记录的错误码均为 `LLM_PROVIDER_ERROR`。只读关联检查显示 7 条的 `understand_request` 模型 Trace 均成功。编排器外层把未分类的图异常也映射到该错误码，因此它不能证明 DeepSeek 调用失败。

## 已确认的环境差异

当前评测脚本在宿主机启动本地 `TaskWorker`，却使用 `BUSINESS_CONNECTOR_BASE_URL=http://simulator:8090`。宿主机无法解析 `simulator`；M4 Worker 容器可以解析该名字，并已只读查到 `order_1001`。订单和补偿场景会调用这个 Connector，与 7 条失败的分布一致。

## 实施顺序

1. 保存历史 Run、失败 case ID、Trace 状态、Agent Run 和模拟系统工单数量。验证宿主机与容器的 DNS 和只读订单查询差异。
2. 让 M4 真实模型评测在现有 Worker 容器内执行，使用容器内的数据库、Embedding、Connector 和 DeepSeek 配置；保持模拟服务控制接口不向局域网暴露。
3. 让每次评测的 task/message/conversation ID 包含 Run ID，避免重跑同一冻结案例时读到旧 Agent Run。图外层异常改用准确的运行错误分类，并只记录异常类型与关联 ID。
4. 先运行不调用外部模型的针对性回归，再运行固定 20 条真实 Smoke。记录 Run ID、逐案例结果、Token/时延、主库写入和 Simulator 工单数前后差值。
5. 运行相关后端测试与 Ruff，写入执行记录。若 20 条未全过，保留失败证据并继续定位；不得改动冻结案例或降低安全门槛。

完整 `verify_m4_readiness.ps1` 仍会先经过 `pip-audit`。单独的 Smoke 复验只能证明这一项技术门禁，不能绕过尚未修复的 `orjson` 审计或代替 M4 Release 冻结。
