# 页面和 MCP 都走 tRPC

原来页面是手写 HTTP，MCP 是另一套工具定义，同一件事两套入口、两套字段。改成一份 proto（`stub/workbench.proto`）生成 tRPC 和 MCP：Workbench 给页面和 MCP 共用，Page（提交、打开目录）只给页面。

8888 是页面、MCP 和反向代理；真正的 RPC 在 8889。同一端口挂两个 yaml 服务会 reuseport 打散，所以拆开。MCP 工具名按 RPC 名蛇形（`GetStatus` → `get_status`）。工具用 proto 上的 `mcp_rule` 显式声明，不再靠注解辅助函数。生成代码引用的内部适配包换成本仓库的 `stub/mcptrpc`。

## Consequences

- 加接口先改 proto，再生成，再写 logic。
- 改了登记要重启，MCP 工具表变了也要重编。
- 旧的 `/api/*` 不再提供。
