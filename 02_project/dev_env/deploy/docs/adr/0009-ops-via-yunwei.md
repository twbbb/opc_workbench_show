# 工作台经 mTLS 调运维台做只读查询

ADR 0001 把查内网 db、redis、日志留给运维台，当时两边只互相放链接。agent 现在要按服务 key 直接查接口监控、机器资源、日志、库，工作台自己做不到：没有腾讯云密钥，也进不了内网。

做法：运维台加一组无会话接口（见运维台 ADR 0003）；工作台用自己的设备证书 `certs/devices/workbench/` 调；服务和 job、云实例、CLS 主题、库的对应写在 `t_service_ops`。MySQL 的地址和库名从本机密钥表的 DSN 取；MySQL 和 Redis 查询都用统一只读账号，Redis 的 AUTH 密码是「用户名@密码」。账号随请求带给运维台，输出里不出现。

## Consequences

- 运维台这组接口要先发到 yw，工作台才能查。
- 工作台多一张设备证书，吊销并 `./deploy.sh index` 之后这些查询全断。
- 运维台在广州，硅谷的 Prometheus、CLS、内网库通不了，不要往 `t_service_ops` 里登记硅谷的。
- 改运维关联写 `t_service_ops` 立刻生效；改密钥表仍要重启。
