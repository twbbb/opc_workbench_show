# 超级个体工作台（opc_workbench_show）

我是老田（老田AI超级个体），15 年后端，4 年大厂 AI 实战。

这是我自己在用的超级个体工作台公开骨架，给能在命令行和代码仓库里干活的技术人对照。自己动手写，或者让 AI 写、自己看得懂，都可以按同一套方法搭：把知识收进来，把主场景的上下文拼齐，把重复流程交出去。不管主力写 Java、Go 还是 Python，写 Node 还是前端，都能长在你自己的手艺和主业场景上。

你要是也在用 Cursor 写代码，装了一堆 MCP 和 Skill，收藏夹里全是提示词，真开一个自己的项目还是会卡在这三处：

1. **知识收不进来。** 上周刚查清的坑，这周新开窗口 AI 又踩一遍。平时踩过的坑和外面看到的好资料，散在公司文档与群聊里，或者压在收藏夹和一次性对话里，干了十年的经验带不走。
2. **一件事拼不齐。** 需求和代码在一处，日志、监控和历史经验又散在别处，前后七八个地方名字还对不上。AI 拿不到完整上下文，只能靠猜。
3. **流程交不出去。** 分不清哪些写成命令，哪些交给 Skill，又有哪些事必须留给自己拍板。全手动会累垮，全甩给 AI 又得通宵返工。

底层大模型是公共基础设施，个人左右不了。唯一能攥在自己手里的，是每次喂给 AI 的知识、上下文和做事流程。背后的式子是 `Y = F(X)`。`F` 各家差距不大，上限取决于你喂进去的 `X`。Cursor 这类通用工具装不下你十几年的私有经验和干活习惯，所以工作台要自己搭。

我用这套工作台登记着 25 个项目、42 个服务和 55 个命令，一个人把线上小程序、出海工具站和长文写作跑通。部门里那套以服务为核的排障底座真实跑过 1000 多单，就是「拼」的出处。

> **本库公开五样内容**：PARA 知识库骨架与分层 `AGENTS.md`，8 张在线系统图解，工作台数据契约（32 张表 SQL、接口协议与架构决策），`workbench` Skill，以及可直接交给 AI 执行的实战参考手册（如自建域名邮箱）。业务源码与运维台留在私有仓，密钥和私人数据只留本机。

## 收、拼、交：在线图解与本库契约

整套方法分三步咬合：

- **收**：内外两路进同一个收件箱，萃取后按 PARA 归位，每层放一份短索引 `AGENTS.md`。新开窗口时，AI 一层层读索引就知道去哪找。
- **拼**：先在具体场景里找出核心对象，围绕它建数据模型，用同一把钥匙拿全上下文。排障以服务为核，开发以产品为核，写作以一篇作品为核。再往上抬一层以人为核，把各个场景接进统一的数据结构与经验回流。
- **交**：先懂再抽。要求每次结果一致的写成命令，重复但要点智能的抽成 Skill，出错代价大的判断留给自己。需求定稿、经验入库和线上发布这三道闸门，人点确认才放行。

点下方图解名称直接在浏览器打开，对照右侧路径看本库里的设计契约：

| 步 | 在线图解（点击打开） | 讲什么 | 本库对应文件 |
|---|---|---|---|
| **总览** | [超级个体工作台总纲](https://twbbb.github.io/opc_workbench_show/%E8%B6%85%E7%BA%A7%E4%B8%AA%E4%BD%93%E5%B7%A5%E4%BD%9C%E5%8F%B0%E6%80%BB%E7%BA%B2.html) | 找核心、建数据模型，串起开发与写作两条闭环 | [AGENTS.md](AGENTS.md) |
| **收** | [知识库架构](https://twbbb.github.io/opc_workbench_show/%E7%9F%A5%E8%AF%86%E5%BA%93%E6%9E%B6%E6%9E%84.html) | PARA 四问归位与分层 `AGENTS.md` 索引设计 | 各目录 `AGENTS.md` |
| **拼** | [工作台介绍](https://twbbb.github.io/opc_workbench_show/%E5%B7%A5%E4%BD%9C%E5%8F%B0%E4%BB%8B%E7%BB%8D.html) | 服务和经验、命令、计划任务、本机分流 | [workbench.proto](02_project/dev_env/deploy/stub/workbench.proto)、[GLOSSARY.md](02_project/dev_env/deploy/GLOSSARY.md) |
| **拼** | [表与接口字典](https://twbbb.github.io/opc_workbench_show/tables-and-apis.html) | 32 张表字段注释与全部接口请求响应的可点击字典 | [schema.sql](02_project/dev_env/deploy/sql/schema.sql) |
| **拼** | [运维台介绍](https://twbbb.github.io/opc_workbench_show/%E8%BF%90%E7%BB%B4%E5%8F%B0%E4%BB%8B%E7%BB%8D.html) | 设备证书、只读查库查日志、监控和每日巡检 | [workbench/ops.md](01_skill/base_skill/skills/workbench/ops.md) |
| **拼** | [公共服务](https://twbbb.github.io/opc_workbench_show/%E5%85%AC%E5%85%B1%E6%9C%8D%E5%8A%A1.html) | 网关、登录、微信凭证、埋点 | [本机分流.md](02_project/dev_env/deploy/docs/本机分流.md) |
| **交** | [开发工作流](https://twbbb.github.io/opc_workbench_show/%E5%BC%80%E5%8F%91%E5%B7%A5%E4%BD%9C%E6%B5%81.html) | Skill 编排、调用树、本地取证测试、小程序调试 | [workbench/SKILL.md](01_skill/base_skill/skills/workbench/SKILL.md)、[docs/adr/](02_project/dev_env/deploy/docs/adr/) |
| **交** | [环境](https://twbbb.github.io/opc_workbench_show/%E7%8E%AF%E5%A2%83.html) | 服务器拓扑、网络隔离、本机环境和发布 | [发布声明.md](02_project/dev_env/deploy/docs/发布声明.md) |

## 实战参考：用 AI 自建域名邮箱（收验证码版）

把「给 AI 干活的提示词」按 `writing-for-agents` 写成可执行手册的实战样例。只要有一台 Linux 服务器和一个域名，填入参数发给 Cursor、Claude Code 等 AI 工具，20 分钟就能基于 Mox 搭出 50MB 内存、无限别名收验证码的个人域名邮箱：

- **直接喂给 AI 的执行手册**：[AI搭建邮箱提示词手册.md](02_项目/邮箱/AI搭建邮箱提示词手册.md)（含环境体检、交叉编译、Nginx 与 Certbot 共用证书、人工/腾讯云 API 自动闸门与验收标准）
- **单文件离线图文指南**：[show-me-mox-selfhost-guide.html](02_项目/邮箱/show-me-mox-selfhost-guide.html)（下载后用浏览器直接打开，含架构图、配置模板、7 大实战避坑与可勾选验收清单）

## 目录结构与 Skill 复用

离开收件箱时按 PARA 四问从上往下归位，停在第一句「有」：

```text
00_收件箱/     刚收进来、还没归位的剪藏和临时文件
01_skill/      给 Agent 用的 Skill（本库公开 base_skill/skills/workbench）
02_project/    代码项目区（公开 dev_env/deploy 工作台契约与决策记录）
02_项目/       正在推进的作品、系统图解 HTML 与实战参考手册（如 邮箱/）
03_领域/       长期要守的责任与标准：开发、IP建设
04_资源/       以后可能用到的参考：AI、内容创作、工具技巧、思考
05_存档/       做完或暂时搁置的项目与文章
```

1. 推进哪个正在做的项目？进 `02_project/` 或 `02_项目/`
2. 守哪项长期责任？进 `03_领域/`
3. 以后还想看？进 `04_资源/`
4. 都不是？进 `05_存档/`

要在本地复用 `workbench` Skill，在仓库根目录执行 `./01_skill/script/sync-to-user.sh`，脚本会自动软链到本机 Cursor、Claude Code 等编辑器的技能目录。

## 对照自检与 1v1 诊断

加下方个人微信，备注「主力技术栈 + 年限」（如 `后端 10年`），领《程序员 3 步搭 AI 工作台自检表》。自检表按「收、拼、交」加「作品」4 个维度列了 12 项，3 分钟就能打完勾。

填完把「总得分 + 你现在卡点的那一项」发回来。我先扫一眼，符合条件的留一次 **20 分钟 AI 工作台 1v1 免费诊断**（每天限约 2 人）。20 分钟里只先问三句：你现在知识是存在哪？上下文散在几个地方？你现在哪件事还在全手动干？当场指清第一个要动手改的点，再给出未来 30 天先干哪三件事。

也可以关注公众号，回复「工作台」三个字，拿同一份自检表入口和本库地址。

| 个人微信 | 公众号 |
| --- | --- |
| <img src="05_存档/个人微信.jpg" alt="个人微信" width="220"> | <img src="05_存档/公众号.png" alt="公众号" width="220"> |
