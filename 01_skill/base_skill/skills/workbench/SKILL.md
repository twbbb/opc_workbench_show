---
name: workbench
description: 工作台 workbench：查项目编码经验和历史需求整包记录，定位服务、看状态、拉分支、本机启停后台、排障与改线上。改项目代码、对齐需求、复用历史方案、审代码、排障或操作服务前读。
---

# 工作台

> 依赖本机自建的工作台（契约见 `02_project/dev_env/deploy`）。没有工作台就不用这个 skill。

## 怎么调

每条单独跑，**help 为准**。在终端跑 `workbench <工具名>`，不走工作台 MCP。这里讲怎么串起来用；每个工具的参数名、是否必填、枚举可选值以 `workbench help <工具名>` 为准。

1. **定工具。** 按「工具」表选工具名。本条还没用过的，先 `workbench help <工具名>`，记下参数名、是否必填、枚举可选值。
   完成：接下来要用的参数名与 help 输出逐字相同。
2. **跑一条。** 一次只执行一条：`workbench <工具名> --参数 值`。枚举写名字，例如 `--kind PROJECT_KIND_PERSONAL`。对象和数组把 JSON 当作一个参数值，例如 `--tags '["planEqual"]'`。大段原文 `--参数 @file:路径`。结果太大加 `--out 路径`。
   完成：这一条的 JSON 已经回来。
3. **往下传。** `code` 为 0 才用结果。`search_service` 的 `result` 是 `SEARCH_RESULT_UNIQUE` 才用它的 `key`；`MULTIPLE` 把候选列给用户选；`NOT_FOUND` 换个词再搜。后面的 `key` / `project_key` / `node` 从返回 JSON 或「字段从哪来」取。
   完成：后续调用的标识都有出处。

写操作（`deploy`、`deploy_config`、`deploy_region`、`restart`、`rollback`）每次先拿到用户明确同意；工作台收到就执行。`start_local` / `stop_local` 只动本机进程，不用事先征得同意。排查工具只读，只通广州。

## 工具

| 要做 | 命令 | 连哪 |
|---|---|---|
| 按归属列项目和每个服务的一行摘要 | `workbench list_projects --kind PROJECT_KIND_PERSONAL` 或 `PROJECT_KIND_COMPANY` | 本机 |
| 按关键词找服务，拿 key | `workbench search_service --query <词>` | 本机 |
| 查项目的已确认有效编码经验（默认带公共经验） | `workbench list_experiences --project_key <项目key>` | 本机 |
| 查项目的需求列表，或拿单条需求的文档/对话/经验/发布整包记录 | `workbench list_requirements --project_key <项目key>`、`workbench get_requirement` | 本机 |
| 看服务的登记和能做的操作、节点、本机进程、正在跑的操作 | `workbench get_service --key <key>` | 本机 |
| 个人服务线上：各节点状态、线上版本、待发布提交 | `workbench get_status --key <key>` | SSH，几秒 |
| 公司服务的分支、改动、落后 master、两个环境 | `workbench get_company_status --key <key>` | 本机 |
| 读、改线上配置原文。路径先从 `list_configs` 拿 | `workbench list_configs`、`get_config`、`save_config` | 本机仓库，不发到节点 |
| 发布历史、某次结果、等它跑完 | `workbench list_runs`、`get_run --wait_seconds <秒>` | 本机 |
| 发布 / 只发配置 / 一个地域整套发 | `workbench deploy`、`deploy_config`、`deploy_region` | 改线上 |
| 重启 / 回滚一个节点 | `workbench restart`、`rollback` | 改线上 |
| 本机启动 / 停止后台服务 | `workbench start_local`、`stop_local` | 本机 |
| 给新服务分端口 | `workbench allocate_ports` | SSH |
| 这个服务登记了哪些监控、机器、日志、库 | `workbench get_ops --key <key>` | 本机 |
| 查看完整登记 | `workbench get_registry` | 本机 |
| 登记项目、服务、节点、变量和类型扩展 | `save_project`、`save_service`、`save_node`、`set_node_var`、`set_service_env`、`save_service_extension` | 本机 |
| 登记运维关联和顺序 | `save_ops_link`、`set_project_order`、`set_service_order`、`set_region_order` | 本机 |
| 删除登记 | `delete_project`、`delete_service`、`delete_node`、`delete_node_var`、`delete_service_env`、`delete_ops_link` | 本机 |
| 导出不含密钥的清单 SQL | `workbench export_catalog` | 本机 |
| 接口监控：维度、多维汇总、趋势 | `get_apm_dims`、`apm_mult_analy`、`apm_trend_analy` | 运维台 |
| 机器和进程资源：汇总、趋势 | `host_mult_analy`、`host_trend_analy` | 运维台 |
| 云 MySQL / 云 Redis 实例监控：综合分析、趋势 | `db_mult_analy`、`db_trend_analy`、`redis_mult_analy`、`redis_trend_analy` | 运维台 |
| 日志 | `workbench search_logs` | 运维台 |
| MySQL / Redis 查数据 | `workbench db_query`、`redis_query` | 运维台 |

## 字段从哪来

| 要的 | 从哪来 |
|---|---|
| `key` | `list_projects` 的 `projects[].services[].key`，或 `search_service` 的 `services[].key` |
| `project_key`（`list_experiences` 等） | 项目在 `02_project/` 下的相对路径（如 `common_server`、`mini/vision`、`company/report_mgr`）、`get_service` 的 `service.project_key`、`list_projects` 的 `projects[].key`，或填 `public` 只查公共经验 |
| `path` | `list_configs` 的 `configs[].path` |
| `node`、`machine` | `get_service` 的 `service.nodes[]` |
| 公司分支、环境、本机状态 | `get_company_status`：`branch`、`behind_master`、`envs[]`、`local` |
| `id`（`get_run`） | 写操作返回的 `run_id`；同一个服务已有操作在跑时用 `running_run_id`（不同服务可以同时发） |
| `name`（`db_*`、`redis_*`、`search_logs` 的 `topics`，登记了多条时） | `get_ops` 的 `links[].name` |
| `dims[].name` | `get_apm_dims` 的 `dims[].name`，大小写照抄 |
| `host_trend_analy` 的 `name` | 机器指标用 `host_mult_analy` 的 `hosts[].name`，进程指标用 `processes[].name` |

## 查看

先定位服务，再围绕服务查询：`workbench list_projects` 不填 `--kind` 返回全部；`--kind PROJECT_KIND_PERSONAL` 或 `PROJECT_KIND_COMPANY` 只看一类。知道名字的一部分用 `workbench search_service --query <词>`，然后 `workbench get_service --key <key>`。个人还是公司看 `project_kind`。个人服务要看线上再 `get_status`，配置用 `list_configs`。公司服务的分支和环境用 `get_company_status`。摘要里没有配置原文、监控和日志。本机进程看 `service.can_local` 和 `service.local`。

## 查编码经验

改项目代码、对齐需求、审代码或排障前，按「字段从哪来」取 `project_key` 跑 `workbench list_experiences --project_key <项目key>`；返回 `4900002`（未登记）或不在 `02_project/` 下时改传 `public`。

逐条核对 `when` 的适用与不适用边界：命中的执行 `correct_action`，有 `verification` 的按锚点核验。项目经验与公共经验、通用规范冲突时，以项目经验为准。
完成：`code` 为 0，且所有 `when` 命中的经验已落入本次方案、代码或排障判断。

## 查历史需求整包记录

复用过往同类功能方案、查某次改动的 `.scratch` 文档/对话/踩坑经验/上线 `checklist`，或给发布关联需求时：先跑 `workbench list_requirements --project_key <项目key>`（可加 `--status`、`--query`），再用返回的 `id` 或 `--project_key <项目key> --slug <标识>` 跑 `workbench get_requirement` 一次拿齐可读文档路径、关联对话、已确认经验、历次发布 `checklist` 和跨项目同名关联。

## 本机启动

用户要在 Mac 上跑后台服务、联调、看本机日志时走这条。只支持 Go 服务（`can_local` 为真）；小程序、静态站没有。

1. **定位。** `workbench search_service --query <词>` 拿 key，`workbench get_service --key <key>` 看 `can_local`。为假就告诉用户这个服务不能本机启动。
   完成：key 对，知道能不能起。
2. **起或停。** 起用 `workbench start_local --key <key>`（已经在跑会先停再编再起，改完代码再调一次就是重启，编译可能要几十秒）。停用 `workbench stop_local --key <key>`。失败看返回的错误和 log。
   完成：`local.state` 是 RUNNING 且端口在听，或已经停掉；失败原因已经告诉用户。
   听上端口后，用这个端口对本机 `db_gateway.t_gw_service` 的 `f_targets`。对上就把 `/api/{f_service}` 分流到本机网关，`f_ws_targets` 非空再加 `/ws/{f_service}`，写在 `local.split`。小程序地址保持线上域名。只有 `stop_local` 摘掉分流。这台 Mac 第一次要先装，步骤见工作台仓库的 `docs/本机分流.md`。

## 排查线上

用户说告警、报错、变慢、数据不对、机器负载高时走这条。**开始前读同目录的 [`ops.md`](ops.md)**：各工具的参数、维度、指标、示例、工具间的桥梁字段和报错处理都在那里。

1. **看登记。** `workbench search_service --query <词>` 拿 key，`workbench get_ops --key <key>` 看登记了哪几种。
   完成：知道这个服务能查哪几种，没登记的已经告诉用户（补登记见 `ops.md` 的「登记」）。
2. **定位。** 按现象选入口，用上一步结果里的桥梁字段接下一步，直到能说出原因或排除掉。
   完成：给出了时间段、接口或节点、具体数字或日志原文；查不到的写明是哪一步没数据、运维台返回的原因是什么。

## 改线上

1. **看清楚，拿同意。** `workbench search_service --query <词>` 拿 key，`workbench get_service --key <key>` 看能做哪些操作，`workbench get_status --key <key>` 看待发布提交和各节点状态。`deploy`、`deploy_config`、`deploy_region` 会先同步代码：提交整个仓库的改动、合进 master、推送。所以先在项目仓库看 `git status` 和当前分支；有改动时写一句 `message`；用户明确要求不提交时才给 `skip_git`。
   完成：用户知道这次发什么、会提交什么，并明确同意了。
2. **发起。** 这次发布前人工做完的事（执行过的 SQL 等）写进 `checklist`；明确属于某条需求时可加 `--requirement <slug或ID>`（未传保持不关联，不暗绑）。有依赖的服务一个一个发，被调方先发。同一时间只能跑一个操作。
3. **等结果。** 用返回的 `run_id` 跑 `workbench get_run --id <run_id> --wait_seconds 120`。超时仍是进行中就再调。失败时看 `log` 和各节点结果。页面上可以暂停或停止：暂停时这条仍是进行中，`get_run` 会一直等到继续跑完、超时或被停止；停止后状态是已停止，当前步骤被杀掉，后面的不再跑，已经换上去的节点不会自动换回。发布或重启工作台自己时，等 `http://127.0.0.1:8888/` 通了，再 `get_run` 同一条，断连不是失败。
   完成：成功，或者失败在哪、线上现在是哪一版已经告诉用户。
4. **核对。** `workbench get_status --key <key>` 看每个节点正常、线上版本是这次的提交。发完想确认没出问题，再用 `workbench apm_mult_analy` 看发布后这段时间的失败率。
   完成：每个节点都对得上，或者对不上的地方已经告诉用户。

## 登记

服务仓库不再放 `deploy.yaml`。项目、服务、节点、发布环境变量、类型扩展、运维关联和顺序都用登记命令写入。参数名用下划线，例如 `--project_key`、`--service_key`；数组和对象传 JSON。先跑 `workbench get_registry` 取得原值和行 ID，写入成功后清单立即重载。

## 示例

```bash
workbench help search_service
workbench list_projects
workbench list_projects --kind PROJECT_KIND_PERSONAL
workbench search_service --query auth
workbench list_experiences --project_key common_server
workbench list_experiences --project_key dev_env/deploy --type EXPERIENCE_TYPE_PITFALL --tags '["planEqual"]' --query 轮次
workbench list_experiences --project_key public
workbench list_requirements --project_key dev_env/deploy
workbench get_requirement --project_key dev_env/deploy --slug 20261113_经验提取
workbench get_service --key common_server/auth
workbench get_status --key common_server/auth
workbench get_ops --key common_server/auth
workbench deploy --key common_server/auth --message '登录加手机号校验' --checklist '["已执行 t_user 加 f_phone 列的 SQL"]' --requirement '20261117_手机号校验'
workbench restart --key common_server/auth --node auth-1
workbench rollback --key common_server/auth --node auth-1
workbench start_local --key common_server/auth
workbench stop_local --key common_server/auth
workbench get_run --id '<run_id>' --wait_seconds 120
workbench new_branch --key '<项目>/<服务>' --scratch 'YYYYMMDD_<需求>'
workbench get_registry
workbench save_project --key mini/shop --title 数学游戏 --kind PROJECT_KIND_PERSONAL
workbench save_service --project_key mini/shop --name shop_server --title 数学游戏后台 --kind SERVICE_KIND_GO --dir mini/shop/shop_server --repo mini/shop/shop_server --region gz
```
