# 代码结构和 MCP

## 代码结构

页面静态文件在 `web/`，`trpcping/` 是装到机器上的小工具，`macos-shell/` 是本机桌面壳（WKWebView，打开 `http://127.0.0.1:8888/`），`cmd/mcp-cli` 是把 MCP 收成命令行的客户端。构建：`go build -o bin/workbench .`（`./start.sh` 会做）；桌面壳由 `macos-shell/build.sh` 编，安装脚本会装到 `/Applications/工作台.app`，并把命令行 `workbench` 装进 PATH 上的 bin。

依赖只能从上往下，下层不认识上层：

```
main.go                 装配：读配置、连库、cache.Init、起 Runner、登记后台任务；挂 8889 的 tRPC 和 8888 的页面/MCP
├── cmd/mcp-cli         命令行：调本机 MCP，install-macos.sh 装成 PATH 上的 workbench
├── service/workbenchsvc  Workbench：MCP。logic 返回业务对象，这里转成协议
├── service/pagesvc     Page：页面专用（提交、打开目录、打开 GoLand、打开 Sourcetree、分支记录、需求页、对话页、经验页、计划任务页），不挂 MCP。同样在这里转协议
├── service/convert     两个入口共用的协议转换：服务、本机进程、线上状态、公司服务状态、操作记录、需求、经验、各枚举。只有一个入口用的留在它自己的 convert.go
├── service/websvc      8888：静态页、/requirement-doc、/mcp、把 /trpc.devtool.workbench.* 转到 8889
├── service/siteproxy   本机分流代理：18443 解 example.com 的 TLS，命中的 path 转到 127.0.0.1:10001，其余回源线上。443/80 由 cmd/siteforward 转过来
├── filters             只认本机；页面写操作要 X-Workbench。/mcp 不加这个头
├── task                后台任务：需求同步、对话分析与经验冲突整理的定时和手动触发
│     ↓
├── logic               只用业务对象做业务，不引用协议包。hint 在这里定
│   ├── catalog         找服务、看服务、状态、配置、发起操作、本机启动
│   ├── company         公司服务的分支、环境、需求分支、本机启动、kuai 快速发布
│   ├── branch          从 origin/master 拉分支
│   ├── ops             个人服务排查。请求和响应仍是协议，原样转给运维台
│   ├── registry        登记写入；校验和 get_registry 读清单
│   ├── workspace       git、打开本机工具
│   ├── runs            操作记录：写入库后起独立进程 workbench run
│   ├── conversation    对话分析
│   ├── experience      编码经验：页面增删改查、状态流转、冲突消解与 MCP 只读召回
│   ├── requirement     项目需求：.scratch 与分支同步、文档预览、对话/经验/操作记录聚合与 MCP 召回
│   ├── plantask        计划任务：建、改、启停、删除、立即执行、停止、超时和任务记录。脚本在独立进程 workbench task-run 里跑
│   └── sitesplit       本机分流表：data/local/site-split.json，start_local 挂上，stop_local 摘掉
│     ↓
├── cache               把原始行组装成清单树，补默认值，做校验；整份原子替换。定时任务组装，登记写完立刻 Reload
├── publish             发布命令：编译、替换变量、rsync、systemd、探活、换回 .prev。独立进程也 cache.Init
│     ↓
├── repo                catalogdao 只返回各表原始行；registrydao 只写；另有 rundao / branchdao / requirementdao / conversationdao / experiencedao / plantaskdao / codebuddy / gitx / nodestatus / desktop / localproc（本机编译、起停、日志末尾）/ gwroute（读本机 db_gateway.t_gw_service）/ yunwei
│     ↓
├── entity              bo（清单上的业务对象和每次请求的组合结构体）/ requirement / experience / conversation / plantask / model / errcode / config / mysql
└── stub                proto、生成的 tRPC/MCP、本机 mcptrpc 适配
```

约定：

- 业务判断只写在 `logic` 以下。入口层按 `entity/errcode` 的码翻译，加一种入口不会改行为。
- 页面发起的操作调的是页面进程自己的二进制子命令（`logic/runs` 起 `…/workbench deploy` 这类进程），和 PATH 上那个 MCP 客户端不是同一个文件。页面、MCP、PATH 上的 `workbench <工具名>` 最终都走到同一套 logic。
- 登记、密钥表、操作记录、运维关联都在本机 MySQL `db_workbench`。项目、服务、节点和类型扩展只从库里读，不再读 `deploy.yaml`、`.kuai.yaml` 或 `company.yaml`。清单由定时任务组装，登记写入后也立刻重载；密钥表改动仍要重启。
- 查监控、机器、日志、库经运维台在内网执行（`repo/yunwei`，mTLS）。MySQL 的地址和库名从密钥表的 DSN 取；MySQL 和 Redis 的查询账号固定为只读账号，随请求带给运维台，不出现在输出里。

## MCP

页面进程自己提供 MCP，地址 `http://127.0.0.1:8888/mcp`（streamable HTTP），和页面共用登记。写操作起独立进程跑，所以同时只能一个操作，工作台自己重启也不断掉这次操作。登录后 LaunchAgent 会自动起。

agent 用本机命令 `workbench`，不把工作台写进 `~/.cursor/mcp.json`。这条命令是薄客户端，打本机 `http://127.0.0.1:8888/mcp`，不是 LaunchAgent 那个页面进程。`./script/install-macos.sh` 会把它装到 PATH 上的 bin（优先 `~/.local/bin`）；只装命令行用 `./script/install-cli.sh`。`workbench list` 列工具，`workbench help search_service` 看参数，`workbench search_service --query auth` 调用。地址可用 `WORKBENCH_MCP_URL` 改。

8888 的页面入口把 tRPC 请求转到 8889。后端地址可用 `WORKBENCH_API_URL` 改，默认 `http://127.0.0.1:8889`。

只接受本机：Host 必须是 127.0.0.1 或 localhost，Origin 要么没有要么是本机，POST 必须是 `application/json`。MCP 要有会话：Cursor 刷新工具表会 GET `/mcp` 开 SSE，无状态模式对 GET 直接 405，客户端就还用旧表。

统一模型是「全局能力 → 项目 → 服务 → 服务信息」。先用 `list_projects` 看项目树，或用 `search_service` 按关键词定位服务，再用服务 key 查询和操作。项目树只带摘要，配置原文、线上状态、监控、日志和运行输出按需查询；跨项目同步、整套发布和操作记录属于全局能力。

agent 按边用：定位、本机启动、拉分支走 workbench skill，在终端跑 `workbench`；个人排障和改线上走 workbench。

| 工具 | 作用 | 会改线上 |
|---|---|---|
| `list_projects` | 按 `kind` 列项目和每个服务的一行摘要。`PROJECT_KIND_PERSONAL`、`PROJECT_KIND_COMPANY` 或 `PROJECT_KIND_KNOWLEDGE`；不填返回三种。不填状态只返回跟进中；`PROJECT_STATUS_ARCHIVED` 只看归档中，`PROJECT_STATUS_ALL` 看全部 | 否 |
| `search_service` | 按名字的一部分找，返回和 `list_projects` 同一种一行摘要。`result` 是 UNIQUE 就用返回的 key；MULTIPLE 要把候选列给用户选；NOT_FOUND 换个词 | 否 |
| `list_experiences` | 按 `project_key`（默认同时带公共经验，`exclude_public` 可关；填 `public` 或设 `public_only` 只看公共经验）、`requirement_id`、`type`、`tags`、`query` 查已确认的有效编码经验；待确认、已忽略和冲突中的不返回 | 否 |
| `list_requirements` | 按 `project_key`、`status`、`query` 查项目的需求摘要（含 `.scratch` 目录、文档/对话/经验/发布计数及跨项目同名关联），按最近活跃时间倒序，默认不含已忽略 | 否 |
| `get_requirement` | 按 `id` 或 `project_key` + `slug` 查单条需求的整包上下文：可读设计与测试结论文档路径、关联对话摘要、已确认有效经验（含关联对话沉淀的公共经验）、历次发布与前置检查 `checklist`、分支记录 | 否 |
| `get_service` | 服务的登记和能做的操作、节点、本机进程、正在跑的操作。不带配置原文和操作记录。个人和公司都能用，用 `project_kind` 区分。公司分支和环境用 `get_company_status` | 否 |
| `get_status` | 个人服务各节点的线上状态和待发布提交。对公司服务会指明改用 `get_company_status` | 否 |
| `get_company_status` | 公司服务的分支、改动、落后 master、本机进程、两个环境能不能发 | 否 |
| `list_configs` / `get_config` / `save_config` | 个人服务的线上配置：先列路径，再读原文，再写回。`path` 从 `list_configs` 取。不发到节点 | 否 |
| `list_runs` / `get_run` | 操作记录，以及一条记录的步骤和输出。等结果用 `get_run --wait_seconds`，0 不等，最大 300 | 否 |
| `deploy` / `deploy_config` / `deploy_region` | 发布、只发配置、按地域整套发布。小程序的发布是本机构建后上传微信开发版；`deploy` 与 `deploy_config` 可选传 `requirement`（项目内 `slug` 或需求 ID）关联需求，不传不自动暗绑 | 是 |
| `restart` / `rollback` | 重启、回滚一个节点；可选传 `requirement` 关联同项目需求 | 是 |
| `start_local` / `stop_local` | 用本机配置在 Mac 上起停后台服务。已经在跑再 `start_local` 会先停再编再起。不改线上 | 否 |
| `new_branch` | 从最新 origin/master 拉 feature 分支并推送。公司服务可带需求 ID；个人服务不需要需求单，可带 `scratch`（`.scratch` 目录名，`YYYYMMDD_<需求>`）。`branch` 可指定沿用的分支名。成功后记入 `t_branch` 并自动确保对应项目需求入库 | 否（推送分支） |
| `kuai_deploy` | 公司服务用 `kuai deploy` 快速发布到 `baseline` 或 `feature`。从本机工作区编译，不卡改动是否提交；可选传 `requirement` 关联同项目需求。进操作记录，用 `get_run --wait_seconds` 等 | 是（公司测试环境） |
| `allocate_ports` | 给一台机器上的新服务分配节点端口，避开登记的和机器上正在监听的 | 否 |
| `get_ops` | 一个服务登记的运维关联：接口监控 job、机器云实例、日志主题、MySQL、Redis。不连运维台 | 否 |
| `get_apm_dims` / `apm_mult_analy` / `apm_trend_analy` | 接口监控的维度、多维汇总、趋势。维度名从 `get_apm_dims` 取 | 否 |
| `host_mult_analy` / `host_trend_analy` | 节点所在机器的 CPU/内存/磁盘/带宽，和进程的协程/堆/句柄 | 否 |
| `db_mult_analy` / `db_trend_analy` | 登记的 MySQL 所在云实例的 CPU/内存/磁盘利用率、QPS、TPS、连接、慢查询。运维台按 `地址:端口` 对上云实例 | 否 |
| `redis_mult_analy` / `redis_trend_analy` | 登记的 Redis 所在云实例的 CPU/内存/连接使用率、Key 总数、连接数、读写请求、慢查询 | 否 |
| `search_logs` | 在登记的 CLS 主题里搜日志 | 否 |
| `db_query` / `redis_query` | 在登记的 MySQL / Redis 上执行一条只读语句或命令 | 否 |
| `get_registry` | 读取项目、服务、节点、类型扩展、运维关联、顺序和全局环境设置；不返回密钥值 | 否 |
| `save_project` / `delete_project` | 新增、修改、删除空项目（挂有服务、需求或编码经验时拒绝） | 本机登记 |
| `save_service` / `delete_service` | 新增、修改、改名、换项目或删除服务；删除时保留操作记录 | 本机登记 |
| `save_node` / `delete_node` | 新增、修改或删除节点 | 本机登记 |
| `set_node_var` / `delete_node_var` | 新增、修改或删除节点变量 | 本机登记 |
| `set_service_env` / `delete_service_env` | 新增、修改或删除服务发布环境变量 | 本机登记 |
| `save_service_extension` | 整体替换服务类型专属字段和公司服务的内部平台应用 | 本机登记 |
| `save_ops_link` / `delete_ops_link` | 新增、修改或删除个人服务的运维关联 | 本机登记 |
| `set_project_order` / `set_service_order` / `set_region_order` | 保存项目、服务和整套发布顺序 | 本机登记 |
| `set_setting` | 保存基线或特性环境名；只允许 `baseline_env`、`feature_env` | 本机登记 |
| `export_catalog` | 导出不含密钥表、需求、对话和经验的完整清单 SQL | 否 |

写操作立即返回 `run_id`，独立进程里跑，用 `get_run --wait_seconds` 等结果。工作台自己重启时 MCP 会断，等页面起来再 `get_run` 同一条。和页面不同的两点：

- `deploy`、`deploy_config`、`deploy_region` 和页面一样先同步代码（见 `docs/adr/0005`）。仓库有未提交改动时必须给 `message`，否则直接拒绝；`skip_git` 跳过同步，只在用户明确要求时用。
- 工具说明里要求先 `get_service` / `get_status` 看清待发布的提交，并得到用户同意；这只是提示，工作台没有第二道确认。
- 页面上点配置文件可以看、改。`get_config` / `save_config` 读写的都是仓库里的原文，密钥仍是变量名。保存不发到节点，要换上去再发配置。
- 公司服务：`list_projects --kind PROJECT_KIND_COMPANY`、`search_service`、`get_service`、`get_company_status`、`start_local`、`stop_local`、记录两件套、`new_branch`、`kuai_deploy` 能用。个人服务的线上工具（`get_status`、`list_configs`、`deploy*`、`restart`、`rollback`、`get_ops`）会返回参数错误，并写明该用哪个工具。登记类型用枚举名。页面是顶栏的「公司」。一键拉取、推送不碰公司仓库。
- 个人服务也能 `new_branch`：不填需求 ID，可带 `scratch`（仓库 `.scratch` 下的目录名，`YYYYMMDD_<需求>`）。公司和个人成功切过去的分支都记在 `t_branch`。页面上当前分支和这些记录都能用 Sourcetree 打开仓库，见 docs/adr/0014。发布仍先合进 master。
- `start_local` / `stop_local` 只动本机进程，不进操作记录，不占发布的服务锁（见 `docs/adr/0011`）。`get_service` 的 `can_local` 为真才能起。
- 页面上后台服务（Go 服务、公司服务）有「GoLand 打开」，只给页面用，没有 MCP 工具。它用 GoLand 打开服务目录，并覆盖写 `.idea/runConfigurations/workbench_local_debug.xml`，配置名「本机调试 <key>」，工作目录、`-conf` 参数、环境变量和本机启动一致。本机配置没准备好时只打开目录。仓库没有 `.gitignore` 掉这个文件时，把它加进该仓库的 `.git/info/exclude`。本机调试起的进程工作台不管，和本机进程用同一个端口；本机启动前发现端口被占会报错，并提示可能是 GoLand 在跑。
