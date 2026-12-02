# 本机按路径把 example.com 分到本机网关

小程序要固定打 https://example.com，本机启动的服务又要在这台 Mac 上接住自己的 path。改每个小程序的 API_BASE 会把没在调的小程序一起改掉，也会把源码改脏。

决定：工作台把 example.com 指到 127.0.0.1，用本机分流决定 path。本机启动听上端口后，用这个端口对 db_gateway.t_gw_service 的 f_targets，挂上 /api/{f_service}，这一行 f_ws_targets 非空再挂 /ws/{f_service}。其余请求回源线上。只有 stop_local 摘掉。工作台没在跑时，这台 Mac 上的 example.com 打不开。

路径不在工作台库里再存一份。t_gw_service 已经有端口和路径。
