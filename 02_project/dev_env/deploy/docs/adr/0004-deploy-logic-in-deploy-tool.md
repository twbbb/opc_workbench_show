---
status: accepted，取代 ADR 0002；发布声明和节点登记部分已被 ADR 0016 取代
---

# 发布逻辑收进工作台，服务只写发布声明和配置

按 ADR 0002，各项目自带发布脚本，可三个 Go 服务共用的 `common_server/common/script/deploy/deploy.sh` 已经说明这些逻辑是通用的，每接入一个项目都要再抄一份，节点、端口还要在脚本和清单里各写一遍。所以改成：每个服务在自己目录下放 `config/deploy/deploy.yaml`（发布声明）、`config/local/`（本机配置）、`config/server/<地域>/`（线上配置）；工作台按发布方式（Go 服务、静态站、小程序）各带一套通用的发布命令（`workbench deploy` 等子命令），读发布声明完成编译、替换变量、rsync、写 systemd unit、探活和失败换回 `.prev`。线上配置连同变量名一起提交，真实值只在本机的密钥表 `secrets.yaml` 里，发布时在本机替换好再传，这样配置能进 git 又不带密码。

## Considered Options

- 项目继续自带脚本，工作台只读声明再调脚本：0002 不用推翻，但通用逻辑还是要每个项目各一份。
- 线上配置不进 git，像原来的 `conf/` 一样只放本机：改配置没有历史，换一台 Mac 就要从线上拉回来。

## Consequences

- 加节点、换机器只改发布声明；nginx upstream、网关的 `t_gw_service.f_targets` 不会自动跟着变，还要手动改。
- 命令行发布也走工作台的子命令，传服务目录即可，不再有各项目的 `deploy*.sh`。
- 线上配置里出现的变量，密钥表里少一个，就在发第一个节点之前失败，什么都不传。
- Cloudflare、云函数项目快要下线，不接入，继续放在清单的 `others` 里，只看不发。
- 迁移按 common_server（wxtoken、auth、gateway）→ shop_server（线上配置从 shop_common 搬回服务目录）→ shop_h5、shop_mini 的顺序；每一批在页面上完整发通一个节点后，再删旧脚本。
