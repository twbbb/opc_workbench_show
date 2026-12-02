# 排查线上：工具用法

`SKILL.md`「排查线上」的参考。在终端跑 `workbench <工具名> --字段 值`，不要调工作台 MCP。下面的 JSON 是参数；对象和数组把 JSON 当作一个参数值。查询经运维台（yw，广州）在内网执行，只读。MySQL 和 Redis 都用只读账号 `read` 连接，不取各服务的业务密码。MySQL 的地址和库名仍可能来自密钥表里的 DSN。

## 公共参数

- **时间**：`start_time` / `end_time` 写 `2006-01-02 15:04:05`（本机时区，北京时间）。都不给是最近 1 小时；只给 `end_time` 是它之前 1 小时。接口和资源最多查 7 天，日志 30 天。
- **对比**：`compare_minutes` 默认 `0` = 往前挪 1440 分钟（前一天同一时段）；`-1` 不对比；`60` 和一小时前比。
  - 返回里 `no_pre` / `no_compare` 为真，说明对比时段没数据（服务那时没上报，或 Prometheus 数据过期）。换成 `60` 这类短的对比再看，不要把它当成“涨了 100%”。
- **先短后长**：先查告警前后 10–30 分钟，看清了再放大。
- **百分比**：`fail_rate`、`change`、CPU、内存这些已经是百分数（2.5 = 2.5%），直接用。
- **`errors`**：每个返回都有。非空表示部分指标没取到，结论里要说明。

## A. 接口监控

数据来自服务推到 Prometheus 的 trpc 指标（`get_ops` 里 `OPS_KIND_APM` 的 target 是 job）。

| `side` | 看什么 |
|---|---|
| `APM_SIDE_SERVER`（默认） | 被调：别人调本服务 |
| `APM_SIDE_CLIENT` | 主调：本服务调下游 |
| `APM_SIDE_CUSTOM` | 自定义上报，`custom` 填 `get_apm_dims` 返回的 `customs` 之一 |

被调常用维度：`CalleeMethod` 被调接口、`CallerService` 主调服务、`CallerMethod` 主调接口、`RemoteAddr` 主调 IP、`Code` 状态码、`instance` 节点。拼 `dims` 前先 `get_apm_dims`，名字大小写照抄；写错的维度名不报错，只会合成一行空值。

**`dims` 语义**：`{"name":"X"}`（`values` 为空）按 X 展开成多行；`{"name":"X","values":["a"]}` 只看 a；不列 = 合在一起。`apm_trend_analy` 的 `dims` 只过滤，不展开。

- 失败 = 状态码非 0。被调默认去掉网关探活 `Ping`，要看给 `include_ping: true`。
- `apm_mult_analy` 每行给请求数、失败数、失败率、平均耗时、P99，各带对比值和变化率；最多 200 行，`more` 是没给的行数。
- `apm_trend_analy` 的 `metric` 必填：`APM_METRIC_REQUESTS`、`APM_METRIC_FAILS`、`APM_METRIC_FAIL_RATE`、`APM_METRIC_SUCCESS_RATE`、`APM_METRIC_AVG_MS`、`APM_METRIC_P95_MS`、`APM_METRIC_P99_MS`。6 小时内 1 分钟一个点，`gap_minutes` 可调。

**定位告警的顺序**：按 `CalleeMethod` 展开找出问题接口 → 锁定该接口按 `Code` 展开看状态码 → 按 `instance` 展开看是不是单个节点 → `apm_trend_analy` 看从几点开始。

```json
// 每个接口的量、失败率、耗时
{"key": "common_server/gateway", "dims": [{"name": "CalleeMethod"}]}

// 一个接口的状态码分布，告警时段，和一小时前比
{"key": "common_server/gateway", "start_time": "2026-10-31 14:00:00", "end_time": "2026-10-31 14:30:00",
 "compare_minutes": 60,
 "dims": [{"name": "CalleeMethod", "values": ["/api/math/Me"]}, {"name": "Code"}]}

// 下游依赖（主调）
{"key": "common_server/gateway", "side": "APM_SIDE_CLIENT", "dims": [{"name": "CalleeService"}, {"name": "CalleeMethod"}]}

// 一个接口的 P99 走势
{"key": "common_server/gateway", "metric": "APM_METRIC_P99_MS",
 "dims": [{"name": "CalleeMethod", "values": ["/api/math/Me"]}]}
```

## B. 机器和进程资源

没有 k8s。“容器资源”分两层：

- **机器**（云监控，按 `OPS_KIND_HOST` 登记的云实例）：`cpu`、`mem`、`disk` 系统盘、`net_in` / `net_out` 外网带宽、`lan_in` / `lan_out` 内网带宽、`tcp` 连接数。是整台机器的数，同一台上的其他服务也算在里面（gzwg 上跑着网关、auth、wxtoken 和 h5）。
- **进程**（Prometheus `<前缀>_trpc_*`，要登记了接口监控）：`goroutine`、`heap`（Go 堆 MB）、`fd`、`proc_tcp`，每个节点一行。

`host_mult_analy` 给时段内的平均、峰值、最后值和对比。`host_trend_analy` 的 `metric` 用 `HOST_METRIC_CPU` … `HOST_METRIC_PROC_TCP`，`name` 只看一台机器或一个节点（进程的 name 形如 `VM-24-7-ubuntu:auth-1`，从 `host_mult_analy` 的 `processes[].name` 抄）。

- 协程或句柄一路涨不回落：泄漏，接着查日志里同时段的超时、连接错误。
- 机器 CPU 高但本服务进程平稳：多半是同机别的服务，换它的 key 查。

```json
{"key": "common_server/auth"}
{"key": "common_server/auth", "metric": "HOST_METRIC_GOROUTINE", "compare_minutes": 60}
{"key": "common_server/auth", "metric": "HOST_METRIC_CPU", "name": "gzwg",
 "start_time": "2026-10-31 13:00:00", "end_time": "2026-10-31 15:00:00"}
```

### 云 MySQL、云 Redis 实例

云监控的实例级指标。运维台按 `get_ops` 里 MySQL / Redis 登记的 `地址:端口`（MySQL 没填 target 时取 DSN 里的）对上云实例，对不上的写进 `errors`。几个关联连到同一实例时合成一行，`name` 用顿号连。

| 工具 | 指标（`metric`） |
|---|---|
| `db_mult_analy` / `db_trend_analy` | `DB_METRIC_CPU`、`_MEM`、`_DISK` 利用率，`_QPS` 每秒执行操作数，`_TPS` 每秒执行事务数，`_CONN_RATE` 连接数利用率，`_CONN` 当前打开连接数，`_SLOW` 慢查询数 |
| `redis_mult_analy` / `redis_trend_analy` | `REDIS_METRIC_CPU`、`_MEM` 使用率，`_KEYS` Key 总个数，`_CONN_RATE` 连接使用率，`_CONN` 连接数量，`_READ` / `_WRITE` 读写请求（次/秒），`_SLOW` 慢查询 |

- 汇总给平均、峰值、最后值和对比；慢查询另给 `total`（时段内合计），看它别看平均。趋势里慢查询每个点是这一段间隔内的次数。
- 指标是整个实例的：几个服务可能共用一个 MySQL 或 Redis 实例（Redis 按 db 号分开），实例上涨了不等于本服务引起的，配合接口监控看是谁的量变了。
- `name` 只看一个关联（`get_ops` 里的 name），空看全部。趋势的 `gap_minutes` 只能落在 1、5、60、1440 档，1 天内默认 1 分钟。
- 连接数利用率高：先看接口监控的量有没有涨，再看是不是哪个服务连接池没回收（进程 `proc_tcp` 一路涨）。慢查询多：`db_query` 用 `EXPLAIN` 看对应 SQL。

```json
{"key": "common_server/auth"}
{"key": "common_server/auth", "metric": "DB_METRIC_SLOW", "compare_minutes": 60}
{"key": "common_server/auth", "metric": "REDIS_METRIC_CONN",
 "start_time": "2026-10-31 13:00:00", "end_time": "2026-10-31 15:00:00"}
```

## C. 日志（search_logs）

在 `get_ops` 登记的 CLS 主题里一起搜，合并后按时间排；`totals` 给每个主题的命中总数和控制台链接。

- **查询顺序**：`requestId` / `traceId` → 用户 ID + 接口名 → 用户 ID → 接口名 + `ERROR`。
- **语法**是 CLS 的 CQL：`AND` / `OR` / `NOT`，`字段:值` 精确匹配。噪声多时逐步加 `NOT`：`ERROR` → `ERROR AND NOT Ping` → `ERROR AND NOT Ping AND NOT push.go`。
- `limit` 默认 20、最大 100；先看 `totals` 有多少条，再决定缩时段还是加条件。
- `text_size` 默认 1000 字符；JSON 或堆栈被截（`truncated`）调到 3000–5000，返回太大就同时调小它和 `limit`。
- 追一个请求的先后顺序给 `asc: true`。
- 一个主题里有两个节点时，按 `file`（日志文件名）区分节点。
- `topics` 只查其中几个主题，值是 `get_ops` 里日志的 `name`。

```json
{"key": "common_server/auth", "query": "ERROR", "start_time": "2026-10-31 14:00:00", "end_time": "2026-10-31 14:30:00"}
{"key": "common_server/auth", "query": "requestId:abc123", "asc": true, "limit": 100, "text_size": 3000}
{"key": "common_server/gateway", "query": "\"/api/math/Me\" AND ERROR AND NOT Ping", "limit": 50}
```

## D. MySQL（db_query）

1. `SHOW TABLES`
2. `DESC 表名`
3. 按表结构写 `SELECT`：带 `WHERE` 和 `LIMIT`，列名写全不用 `*`，统计用 `COUNT` / `GROUP BY` 在 SQL 里算完。

- 一次一条，只能 `SELECT` / `SHOW` / `DESC` / `EXPLAIN` / `WITH`；加锁、写文件、`SLEEP` 会被拒。会话是只读事务，超过 20 秒被掐。
- `limit` 默认 100、最大 500；单元格截到 2000 字符；`NULL` 显示 `\N`。
- `database` 不给用登记的库（或 DSN 里的）；同实例别的库可以显式给。
- 慢 SQL 先 `EXPLAIN` 看走没走索引。

```json
{"key": "common_server/auth", "sql": "SHOW TABLES"}
{"key": "common_server/auth", "sql": "SELECT f_id, f_status, f_create_time FROM t_user WHERE f_openid = 'xxx' LIMIT 10"}
```

## E. Redis（redis_query）

- `args` 是命令和参数的数组。先 `TYPE key`，再按类型读：`GET`、`HGETALL` / `HGET`、`LRANGE`、`SMEMBERS`、`ZRANGE ... WITHSCORES`、`TTL`。
- 找 key 用 `SCAN 0 MATCH 前缀* COUNT 100`，返回的游标不为 0 就接着扫。`KEYS`、`CONFIG`、`ACL` 和写命令都会被拒。
- 所有服务共用一个 Redis 实例，按 db 号分开（auth 0、gateway 1、wxtoken 2、baby 3）。`db` 不给用登记的，跨服务看要换 key，不要手改 db。
- 输出格式同 redis-cli，超 64KB 截断。

```json
{"key": "common_server/auth", "args": ["SCAN", "0", "MATCH", "sess:*", "COUNT", "100"]}
{"key": "common_server/auth", "args": ["TTL", "sess:abc"]}
```

## F. 工具间的桥梁字段

| 从 → 到 | 桥梁 | 怎么接 |
|---|---|---|
| 接口监控 → 日志 | `CalleeMethod` + 时间段 | 接口名和 `ERROR` 拼 `query`，时间段照抄 |
| 接口监控 → 进程资源 | `instance` | 按 `instance` 展开发现单节点异常 → `host_trend_analy` 的 `name` 填它 |
| 接口监控 → 日志 | `Code` | 状态码当关键词搜，看具体报错 |
| 日志 → 日志 | `requestId` / `traceId` | 从一条报错里取出来，`asc: true` 重查整条链路 |
| 日志 → MySQL / Redis | 用户 ID、订单号、key 前缀 | 拿到具体值再去库里核对数据 |
| 接口监控 → 库实例 | 耗时变长的时间段 | `db_mult_analy` / `redis_mult_analy` 同时段看 CPU、连接、慢查询有没有跟着涨 |
| 库实例 → MySQL | 慢查询突增的时间点 | `db_query` 对可疑 SQL 跑 `EXPLAIN` |
| 资源 → 发布历史 | 突变的时间点 | `list_runs` 看那时有没有发布或重启 |
| 任意 → 改线上 | 定位到的原因 | 修复要发布时回到 `SKILL.md`「改线上」，先拿同意 |

## 登记与报错

先用 `workbench get_registry` 取服务现有的 `ops` 和行 ID。新增或修改用 `workbench save_ops_link`，删除用 `workbench delete_ops_link`。`kind` 用 `OPS_KIND_APM`、`OPS_KIND_HOST`、`OPS_KIND_LOG`、`OPS_KIND_MYSQL`、`OPS_KIND_REDIS`。新增时不填 `id`。参数名用下划线，例如：

```bash
workbench save_ops_link --service_key common_server/auth \
  --kind OPS_KIND_LOG --name default --target '<CLS topic ID>'
```

登记写入后立即生效。MySQL 地址和库名若来自密钥表里的 DSN，改了 DSN 要重启工作台。查询账号不在密钥表里。

| 错误码 | 意思 | 怎么办 |
|---|---|---|
| 4900010 | 这个服务没登记这一种 | 告诉用户缺哪种，给出对应的 `save_ops_link` 命令，等用户确认后再登记 |
| 4900011 | 运维台按请求拒绝（语句不是只读、维度名不对、主题不存在等） | 按返回原因改参数 |
| 4900007 | 密钥表缺变量或 DSN 格式不对 | 告诉用户缺哪个键名，补上后重启工作台 |
| 5900005 | 连不上运维台或运维台内部错 | 原样告诉用户；可能是 yw 挂了、证书被吊销、运维台还没发这组接口 |
