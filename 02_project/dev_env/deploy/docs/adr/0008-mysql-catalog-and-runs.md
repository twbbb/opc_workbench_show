# 清单、密钥表、发布历史进本机 MySQL

> 项目、服务、节点和顺序的旧表，以及「改登记要重启」，已被 ADR 0016 取代。一次性 `workbench import` 已删除；密钥表和操作记录仍按本 ADR。

原来登记在 `manifest.yaml`，密钥表在 `secrets.yaml`，发布历史在 `data/runs/`。三份文件各管一块，改登记要手改 YAML，历史不好查。改成本机 MySQL `db_workbench`（127.0.0.1:3306）：地域、机器、归类、服务目录、旧格式项目、密钥表、发布历史都在库里。各服务的 `deploy.yaml` 仍跟代码走。

旧文件用 `bin/workbench import` 导一次，原文件留着当备份。密钥表的值只在 `t_secret` 和内存里的 Catalog，页面和 MCP 碰它时只按键名，输出里只出现键名。

## Consequences

- 改登记（加服务目录、整套发布顺序、密钥）写库，然后重启工作台。
- 本机 MySQL 没起来时工作台起不来。
- 不再读 `manifest.yaml` / `secrets.yaml`；发布子命令也不再要 `-manifest`。
