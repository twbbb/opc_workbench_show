---
status: accepted，补充 ADR 0016 里个人项目的上层归类
---

# 个人项目加最多两级的项目类别，显式登记在库里

日期：2026-11-13

## 决定

在工作台库新增 `t_project_category`，给个人项目加最多两级的项目类别（例如一级 `plugin`「插件」下分 `plugin/chrome`「浏览器插件」、`plugin/cursor`「Cursor 插件」、`plugin/obsidian`「Obsidian 插件」；其余如 `common_server`「公共服务」、`mini`「小程序项目」只有一级）。`t_project` 加 `f_category_id`：个人项目必须挂在没有子类别的叶子类别下，项目顺序改为同类别内排序；公司项目不分项目类别，`f_category_id` 固定为 0，仍按公司项目整体排序。

类别与项目一样显式登记在库里，走 `workbench` 命令和页面登记管理维护，随 `export_catalog` 导出，不按 `02_project` 目录前缀自动推断。`plugin` 下原来的中间目录项目（`plugin/chrome`、`plugin/cursor`、`plugin/obsidian`）改为二级类别，真正的项目下探到各具体插件目录（如 `plugin/cursor/zh-trans`）。项目卡片的 git 状态和提交能力收紧为「项目目录自身含 `.git` 且非多仓库项目」，避免非独立 git 目录误提交外层仓库。

## 原因

个人项目增加到二十多个后，公共服务、小程序、开发环境、开发工具、其他工具、出海站点、公共库和各类插件平铺在同一层，个人页、登记管理和对话页下拉框都难以快速扫视。`plugin` 天然有「插件 → 宿主平台 → 具体插件」三层，若仍把 `plugin/cursor` 这类中间目录当项目，打开目录和对话归属都落不到具体插件上。

## Considered Options

- 按项目 `key` 的目录前缀在代码里自动推导类别：违反 ADR 0016 清单全部显式入库的边界，类别显示名、顺序和一二级层级仍要另找地方存，改目录或调顺序还会牵动推导规则。
- 类别只做一层平铺（把 `plugin/chrome`、`plugin/cursor`、`plugin/obsidian` 直接当三个顶层类别）：顶层类别膨胀，丢失「插件」这一层的聚合视图和对话按大类筛选的能力。
- 允许同一类别下同时挂子类别和项目：页面渲染、拖拽排序和项目归属校验都会出现同层混排歧义，强制挂叶子类别更干净。
