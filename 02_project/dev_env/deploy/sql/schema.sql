-- 工作台完整建库脚本（32 张正式表）。只在本机 MySQL（127.0.0.1:3306）。
-- 新电脑建库执行：mysql -uroot --default-character-set=utf8mb4 < sql/schema.sql

CREATE DATABASE IF NOT EXISTS db_workbench DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE db_workbench;

CREATE TABLE IF NOT EXISTS `t_region` (
  `f_id` varchar(32) NOT NULL DEFAULT '' COMMENT '地域编号，例如 gz',
  `f_name` varchar(64) NOT NULL DEFAULT '' COMMENT '地域名，例如 广州',
  `f_seq` int NOT NULL DEFAULT '0' COMMENT '页面上的顺序',
  PRIMARY KEY (`f_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='地域';

CREATE TABLE IF NOT EXISTS `t_machine` (
  `f_id` varchar(32) NOT NULL DEFAULT '' COMMENT '机器编号，也是 ssh 别名',
  `f_region` varchar(32) NOT NULL DEFAULT '' COMMENT '所在地域',
  `f_note` varchar(255) NOT NULL DEFAULT '' COMMENT '说明',
  `f_seq` int NOT NULL DEFAULT '0' COMMENT '顺序',
  PRIMARY KEY (`f_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='机器';

CREATE TABLE IF NOT EXISTS `t_project` (
  `f_id` bigint NOT NULL AUTO_INCREMENT COMMENT '自增主键',
  `f_dir` varchar(512) NOT NULL DEFAULT '' COMMENT '项目 key。个人和公司项目相对 02_project；知识项目相对知识库根，例如 03_领域/家庭',
  `f_title` varchar(128) NOT NULL DEFAULT '' COMMENT '显示名',
  `f_kind` tinyint NOT NULL DEFAULT '1' COMMENT '项目归属:1=个人,2=公司,3=知识',
  `f_status` tinyint NOT NULL DEFAULT '1' COMMENT '项目状态:1=跟进中,2=归档中',
  `f_note` text NOT NULL COMMENT '备注。知识项目是该目录 AGENTS.md 的全文，分析时当作描述',
  `f_seq` int NOT NULL DEFAULT '0' COMMENT '页面上的顺序',
  PRIMARY KEY (`f_id`),
  UNIQUE KEY `uk_dir` (`f_dir`(191))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='项目';

CREATE TABLE IF NOT EXISTS `t_service` (
  `f_id` bigint NOT NULL AUTO_INCREMENT COMMENT '自增主键',
  `f_project_id` bigint NOT NULL DEFAULT '0' COMMENT '所属项目 ID',
  `f_name` varchar(128) NOT NULL DEFAULT '' COMMENT '项目内的服务名，不含斜杠',
  `f_title` varchar(128) NOT NULL DEFAULT '' COMMENT '显示名',
  `f_type` tinyint NOT NULL DEFAULT '1' COMMENT '服务类型:1=Go服务,2=静态站,3=小程序,4=脚本,5=只看',
  `f_dir` varchar(512) NOT NULL DEFAULT '' COMMENT '服务目录，相对 02_project',
  `f_repo` varchar(512) NOT NULL DEFAULT '' COMMENT '实际仓库，相对 02_project',
  `f_region` varchar(32) NOT NULL DEFAULT '' COMMENT '主地域',
  `f_note` varchar(1024) NOT NULL DEFAULT '' COMMENT '备注',
  `f_seq` int NOT NULL DEFAULT '0' COMMENT '项目内的顺序',
  PRIMARY KEY (`f_id`),
  UNIQUE KEY `uk_project_name` (`f_project_id`,`f_name`),
  KEY `idx_project_seq` (`f_project_id`,`f_seq`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='服务';

CREATE TABLE IF NOT EXISTS `t_service_node` (
  `f_id` bigint NOT NULL AUTO_INCREMENT COMMENT '自增主键',
  `f_service_id` bigint NOT NULL DEFAULT '0' COMMENT '所属服务 ID',
  `f_name` varchar(128) NOT NULL DEFAULT '' COMMENT '节点名，全局唯一',
  `f_machine` varchar(32) NOT NULL DEFAULT '' COMMENT '机器编号，空表示本机',
  `f_port` int NOT NULL DEFAULT '0' COMMENT '业务端口，0 表示不查',
  `f_unit` varchar(128) NOT NULL DEFAULT '' COMMENT 'systemd 单元',
  `f_dir` varchar(512) NOT NULL DEFAULT '' COMMENT '机器上的目录',
  `f_bin` varchar(128) NOT NULL DEFAULT '' COMMENT '二进制名',
  `f_probe` varchar(1024) NOT NULL DEFAULT '' COMMENT '节点探活命令',
  `f_deploy` text NOT NULL COMMENT '节点发布命令，JSON 数组；空表示用类型默认命令',
  `f_note` varchar(1024) NOT NULL DEFAULT '' COMMENT '备注',
  `f_seq` int NOT NULL DEFAULT '0' COMMENT '服务内的顺序',
  PRIMARY KEY (`f_id`),
  UNIQUE KEY `uk_name` (`f_name`),
  KEY `idx_service_seq` (`f_service_id`,`f_seq`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='服务节点';

CREATE TABLE IF NOT EXISTS `t_service_node_var` (
  `f_id` bigint NOT NULL AUTO_INCREMENT COMMENT '自增主键',
  `f_node_id` bigint NOT NULL DEFAULT '0' COMMENT '所属节点 ID',
  `f_name` varchar(128) NOT NULL DEFAULT '' COMMENT '变量名',
  `f_value` varchar(1024) NOT NULL DEFAULT '' COMMENT '变量值',
  PRIMARY KEY (`f_id`),
  UNIQUE KEY `uk_node_name` (`f_node_id`,`f_name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='服务节点变量';

CREATE TABLE IF NOT EXISTS `t_service_env` (
  `f_id` bigint NOT NULL AUTO_INCREMENT COMMENT '自增主键',
  `f_service_id` bigint NOT NULL DEFAULT '0' COMMENT '所属服务 ID',
  `f_name` varchar(128) NOT NULL DEFAULT '' COMMENT '环境变量名',
  `f_value` varchar(1024) NOT NULL DEFAULT '' COMMENT '环境变量值',
  PRIMARY KEY (`f_id`),
  UNIQUE KEY `uk_service_name` (`f_service_id`,`f_name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='服务发布环境变量';

CREATE TABLE IF NOT EXISTS `t_service_go` (
  `f_service_id` bigint NOT NULL DEFAULT '0' COMMENT '服务 ID',
  `f_probe` varchar(1024) NOT NULL DEFAULT '' COMMENT '服务探活，空表示 ping',
  PRIMARY KEY (`f_service_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='Go 服务专属信息';

CREATE TABLE IF NOT EXISTS `t_service_static` (
  `f_service_id` bigint NOT NULL DEFAULT '0' COMMENT '服务 ID',
  `f_probe_url` varchar(512) NOT NULL DEFAULT '' COMMENT '从本机访问的探活地址',
  PRIMARY KEY (`f_service_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='静态站专属信息';

CREATE TABLE IF NOT EXISTS `t_service_mini` (
  `f_service_id` bigint NOT NULL DEFAULT '0' COMMENT '服务 ID',
  `f_version_file` varchar(512) NOT NULL DEFAULT '' COMMENT '版本文件，相对服务目录',
  PRIMARY KEY (`f_service_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='小程序专属信息';

CREATE TABLE IF NOT EXISTS `t_service_mini_step` (
  `f_id` bigint NOT NULL AUTO_INCREMENT COMMENT '自增主键',
  `f_service_id` bigint NOT NULL DEFAULT '0' COMMENT '所属服务 ID',
  `f_kind` tinyint NOT NULL DEFAULT '1' COMMENT '步骤类型:1=构建命令,2=必须存在的文件',
  `f_seq` int NOT NULL DEFAULT '0' COMMENT '同类步骤内的顺序',
  `f_text` varchar(1024) NOT NULL DEFAULT '' COMMENT '命令或文件路径',
  PRIMARY KEY (`f_id`),
  UNIQUE KEY `uk_service_kind_seq` (`f_service_id`,`f_kind`,`f_seq`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='小程序构建步骤';

CREATE TABLE IF NOT EXISTS `t_service_script` (
  `f_service_id` bigint NOT NULL DEFAULT '0' COMMENT '服务 ID',
  `f_probe_url` varchar(512) NOT NULL DEFAULT '' COMMENT '从本机访问的探活地址',
  `f_deploy` text NOT NULL COMMENT '发布命令，JSON 数组',
  `f_restart` text NOT NULL COMMENT '重启命令，JSON 数组',
  `f_rollback` text NOT NULL COMMENT '回滚命令，JSON 数组',
  PRIMARY KEY (`f_service_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='脚本服务专属信息';

CREATE TABLE IF NOT EXISTS `t_service_view` (
  `f_service_id` bigint NOT NULL DEFAULT '0' COMMENT '服务 ID',
  `f_site` varchar(512) NOT NULL DEFAULT '' COMMENT '对外地址',
  `f_command` varchar(1024) NOT NULL DEFAULT '' COMMENT '在服务目录执行的命令',
  PRIMARY KEY (`f_service_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='只看服务专属信息';

CREATE TABLE IF NOT EXISTS `t_service_company` (
  `f_service_id` bigint NOT NULL DEFAULT '0' COMMENT '服务 ID',
  `f_zhiyan_app` varchar(128) NOT NULL DEFAULT '' COMMENT '内部平台应用英文名',
  `f_zhiyan_app_id` bigint NOT NULL DEFAULT '0' COMMENT '内部平台应用 ID',
  PRIMARY KEY (`f_service_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='公司服务专属信息';

CREATE TABLE IF NOT EXISTS `t_region_order` (
  `f_id` bigint NOT NULL AUTO_INCREMENT COMMENT '自增主键',
  `f_region` varchar(32) NOT NULL DEFAULT '' COMMENT '地域编号',
  `f_seq` int NOT NULL DEFAULT '0' COMMENT '整套发布里的顺序，被调方在前',
  `f_service_id` bigint NOT NULL DEFAULT '0' COMMENT '服务 ID',
  PRIMARY KEY (`f_id`),
  UNIQUE KEY `uk_region_service_id` (`f_region`,`f_service_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='按地域整套发布的顺序';

CREATE TABLE IF NOT EXISTS `t_setting` (
  `f_name` varchar(128) NOT NULL DEFAULT '' COMMENT '设置名',
  `f_value` varchar(1024) NOT NULL DEFAULT '' COMMENT '设置值',
  PRIMARY KEY (`f_name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='全局设置';

CREATE TABLE IF NOT EXISTS `t_secret` (
  `f_name` varchar(128) NOT NULL DEFAULT '' COMMENT '变量名，线上配置里写成 ${变量名}',
  `f_value` text NOT NULL COMMENT '真实值，只在本机',
  `f_desc` varchar(512) NOT NULL DEFAULT '' COMMENT '这个变量做什么用',
  `f_updated_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '最后修改时间',
  PRIMARY KEY (`f_name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='密钥表';

CREATE TABLE IF NOT EXISTS `t_service_ops` (
  `f_id` bigint NOT NULL AUTO_INCREMENT COMMENT '自增主键',
  `f_service_id` bigint NOT NULL DEFAULT '0' COMMENT '服务 ID',
  `f_kind` tinyint NOT NULL DEFAULT '1' COMMENT '种类:1=接口监控,2=机器资源,3=日志,4=MySQL,5=Redis',
  `f_name` varchar(64) NOT NULL DEFAULT '' COMMENT '同一种里的名字，有多条时查询用它选',
  `f_target` varchar(255) NOT NULL DEFAULT '' COMMENT '接口监控=Prometheus job,机器资源=云实例 ID,日志=CLS 主题 ID,MySQL=地址:端口（空取 DSN 里的）,Redis=地址:端口',
  `f_db` varchar(64) NOT NULL DEFAULT '' COMMENT 'MySQL 库名（空取 DSN 里的），Redis db 号',
  `f_secret` varchar(128) NOT NULL DEFAULT '' COMMENT '密钥表变量名：MySQL 为 DSN（仅取地址和库名），其余类型不用',
  `f_note` varchar(255) NOT NULL DEFAULT '' COMMENT '说明',
  `f_seq` int NOT NULL DEFAULT '0' COMMENT '同一种里的顺序',
  PRIMARY KEY (`f_id`),
  UNIQUE KEY `uk_service_id_kind_name` (`f_service_id`,`f_kind`,`f_name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='服务的运维关联';

CREATE TABLE IF NOT EXISTS `t_run` (
  `f_id` varchar(32) NOT NULL DEFAULT '' COMMENT '记录编号，发起时间 20060102-150405，同一秒再加 -2、-3',
  `f_kind` tinyint NOT NULL DEFAULT '1' COMMENT '操作:1=发布,2=发配置,3=重启,4=回滚,5=整套发布,6=公司服务快速发布',
  `f_title` varchar(255) NOT NULL DEFAULT '' COMMENT '标题，例如 发布 common_server/auth',
  `f_status` tinyint NOT NULL DEFAULT '1' COMMENT '状态:1=进行中,2=成功,3=失败,4=中断,5=已停止',
  `f_requirement_id` bigint NOT NULL DEFAULT '0' COMMENT '关联需求 ID；0 表示未关联需求',
  `f_started_at` datetime(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) COMMENT '开始时间',
  `f_ended_at` datetime(3) DEFAULT NULL COMMENT '结束时间，没结束为 NULL',
  `f_log_size` bigint NOT NULL DEFAULT '0' COMMENT '输出的总字节数',
  PRIMARY KEY (`f_id`),
  KEY `idx_started` (`f_started_at`),
  KEY `idx_requirement_started` (`f_requirement_id`,`f_started_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='发布历史：一次发布、发配置、重启、回滚或整套发布';

CREATE TABLE IF NOT EXISTS `t_run_step` (
  `f_id` bigint NOT NULL AUTO_INCREMENT COMMENT '自增主键',
  `f_run_id` varchar(32) NOT NULL DEFAULT '' COMMENT '记录编号',
  `f_seq` int NOT NULL DEFAULT '0' COMMENT '步骤顺序，从 0 起',
  `f_kind` tinyint NOT NULL DEFAULT '1' COMMENT '步骤类型:1=服务的操作,2=同步代码',
  `f_service_id` bigint NOT NULL DEFAULT '0' COMMENT '服务 ID；同步代码或已删服务为 0',
  `f_service_key` varchar(512) NOT NULL DEFAULT '' COMMENT '操作当时的服务 key',
  `f_node` varchar(64) NOT NULL DEFAULT '' COMMENT '重启、回滚针对的节点',
  `f_args` text NOT NULL COMMENT '执行的命令，JSON 数组',
  `f_commit` varchar(64) NOT NULL DEFAULT '' COMMENT '发起时本地 HEAD，子命令打了 ::commit 就换成实际编译的那个',
  `f_dirty` tinyint NOT NULL DEFAULT '0' COMMENT '编译时有没有未提交改动:0=没有,1=有',
  `f_status` tinyint NOT NULL DEFAULT '1' COMMENT '状态:1=等待,2=进行中,3=成功,4=失败,5=跳过,6=已停止',
  `f_exit_code` int NOT NULL DEFAULT '0' COMMENT '退出码，起不来为 -1',
  PRIMARY KEY (`f_id`),
  UNIQUE KEY `uk_run_seq` (`f_run_id`,`f_seq`),
  KEY `idx_service_id` (`f_service_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='发布历史的步骤';

CREATE TABLE IF NOT EXISTS `t_run_node` (
  `f_id` bigint NOT NULL AUTO_INCREMENT COMMENT '自增主键',
  `f_run_id` varchar(32) NOT NULL DEFAULT '' COMMENT '记录编号',
  `f_step_seq` int NOT NULL DEFAULT '0' COMMENT '步骤顺序',
  `f_seq` int NOT NULL DEFAULT '0' COMMENT '步骤里的顺序',
  `f_name` varchar(64) NOT NULL DEFAULT '' COMMENT '节点名',
  `f_status` tinyint NOT NULL DEFAULT '1' COMMENT '状态:1=等待,2=进行中,3=成功,4=失败',
  `f_rolled_back` tinyint NOT NULL DEFAULT '0' COMMENT '失败后是否已换回上一版:0=否,1=是',
  PRIMARY KEY (`f_id`),
  UNIQUE KEY `uk_run_step_seq` (`f_run_id`,`f_step_seq`,`f_seq`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='发布历史里每个节点的结果';

CREATE TABLE IF NOT EXISTS `t_run_check` (
  `f_id` bigint NOT NULL AUTO_INCREMENT COMMENT '自增主键',
  `f_run_id` varchar(32) NOT NULL DEFAULT '' COMMENT '记录编号',
  `f_seq` int NOT NULL DEFAULT '0' COMMENT '顺序',
  `f_text` varchar(1024) NOT NULL DEFAULT '' COMMENT '前置检查的一条，发起时已勾上',
  PRIMARY KEY (`f_id`),
  KEY `idx_run` (`f_run_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='前置检查';

CREATE TABLE IF NOT EXISTS `t_run_log` (
  `f_id` bigint NOT NULL AUTO_INCREMENT COMMENT '自增主键',
  `f_run_id` varchar(32) NOT NULL DEFAULT '' COMMENT '记录编号',
  `f_offset` bigint NOT NULL DEFAULT '0' COMMENT '这一段在整份输出里的起始字节',
  `f_size` int NOT NULL DEFAULT '0' COMMENT '这一段的字节数',
  `f_text` mediumtext NOT NULL COMMENT '输出原文',
  PRIMARY KEY (`f_id`),
  UNIQUE KEY `uk_run_offset` (`f_run_id`,`f_offset`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='发布历史的输出，边跑边追加';

CREATE TABLE IF NOT EXISTS `t_branch` (
  `f_id` bigint NOT NULL AUTO_INCREMENT COMMENT '自增主键',
  `f_service_id` bigint NOT NULL DEFAULT '0' COMMENT '服务 ID',
  `f_repo` varchar(512) NOT NULL DEFAULT '' COMMENT '仓库绝对路径',
  `f_branch` varchar(255) NOT NULL DEFAULT '' COMMENT '分支名',
  `f_label` varchar(255) NOT NULL DEFAULT '' COMMENT '说明：公司是需求 ID，个人是 .scratch 目录名',
  `f_created_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '记下的时间',
  PRIMARY KEY (`f_id`),
  UNIQUE KEY `uk_repo_branch` (`f_repo`(191),`f_branch`(128)),
  KEY `idx_service_id` (`f_service_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='工作台建过或切到过的分支';

CREATE TABLE IF NOT EXISTS `t_conversation` (
  `f_id` bigint NOT NULL AUTO_INCREMENT COMMENT '自增主键',
  `f_cursor_id` varchar(64) NOT NULL DEFAULT '' COMMENT 'Cursor 对话 id',
  `f_title` varchar(1024) NOT NULL DEFAULT '' COMMENT '标题',
  `f_file_path` varchar(1024) NOT NULL DEFAULT '' COMMENT '对话文件绝对路径',
  `f_summary` varchar(1024) NOT NULL DEFAULT '' COMMENT '描述，不超过三句；还没分析成功过为空',
  `f_status` tinyint NOT NULL DEFAULT '1' COMMENT '状态:0=未知,1=未分析,2=已分析,3=失败,4=已删除',
  `f_error` varchar(1024) NOT NULL DEFAULT '' COMMENT '最近一次分析失败原因；成功或未分析过为空',
  `f_source_updated_at` datetime NOT NULL COMMENT 'Cursor 里这条对话的最后更新时间（含子任务）',
  `f_analyzed_at` datetime DEFAULT NULL COMMENT '最近一次分析成功的时间',
  PRIMARY KEY (`f_id`),
  UNIQUE KEY `uk_cursor_id` (`f_cursor_id`),
  KEY `idx_status_updated` (`f_status`,`f_source_updated_at`),
  KEY `idx_updated` (`f_source_updated_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='一条对话一行';

CREATE TABLE IF NOT EXISTS `t_conversation_project` (
  `f_id` bigint NOT NULL AUTO_INCREMENT COMMENT '自增主键',
  `f_cursor_id` varchar(64) NOT NULL DEFAULT '' COMMENT 'Cursor 对话 id',
  `f_project_id` bigint NOT NULL DEFAULT '0' COMMENT '项目 ID',
  PRIMARY KEY (`f_id`),
  UNIQUE KEY `uk_cursor_project_id` (`f_cursor_id`,`f_project_id`),
  KEY `idx_project_id` (`f_project_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='对话归属的项目，一条对话最多三行，没有行就是未归属';

CREATE TABLE IF NOT EXISTS `t_conversation_round` (
  `f_id` bigint NOT NULL AUTO_INCREMENT COMMENT '自增主键',
  `f_started_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '本轮开始时间',
  `f_ended_at` datetime DEFAULT NULL COMMENT '本轮结束时间，没结束为空',
  `f_until` datetime DEFAULT NULL COMMENT '本轮处理到的那条线，开始时的现在减两小时',
  `f_status` tinyint NOT NULL DEFAULT '1' COMMENT '状态:0=未知,1=进行中,2=完成,3=到时停止,4=失败',
  PRIMARY KEY (`f_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='对话分析的一轮';

CREATE TABLE IF NOT EXISTS `t_experience` (
  `f_id` bigint NOT NULL AUTO_INCREMENT COMMENT '自增主键',
  `f_cursor_id` varchar(64) NOT NULL DEFAULT '' COMMENT '来源 Cursor 对话 id；页面手动新增时为空',
  `f_project_id` bigint NOT NULL DEFAULT '0' COMMENT '经验归属项目 ID；0=公共，-1=未归属，大于 0 是项目 ID',
  `f_requirement_id` bigint NOT NULL DEFAULT '0' COMMENT '关联需求 ID；0 表示未关联具体需求',
  `f_type` tinyint NOT NULL DEFAULT '1' COMMENT '经验类型:1=隐藏约束(pitfall),2=数据链路(dataflow),3=术语指引(naming)',
  `f_status` tinyint NOT NULL DEFAULT '1' COMMENT '经验状态:1=待确认,2=已确认,3=已忽略,4=冲突',
  `f_tags` text NOT NULL COMMENT '检索标签，JSON 字符串数组，例如 ["删除后复活","planEqual"]',
  `f_when` varchar(1024) NOT NULL DEFAULT '' COMMENT '适用场景与不适用边界',
  `f_what` text NOT NULL COMMENT '机制与事实描述',
  `f_why` text NOT NULL COMMENT '隐藏因果与违反表现',
  `f_default_action` varchar(1024) NOT NULL DEFAULT '' COMMENT '不知道本条时默认容易做错的具体动作',
  `f_correct_action` varchar(1024) NOT NULL DEFAULT '' COMMENT '知道本条后应改成的具体动作',
  `f_verification` varchar(1024) NOT NULL DEFAULT '' COMMENT '存活确认与首查锚点（单测名、SQL、日志签名）；纯业务规则可为空',
  `f_conflict_ids` varchar(512) NOT NULL DEFAULT '' COMMENT '状态为冲突时撞上的已确认经验 ID，JSON 整数数组，例如 [12,18]；非冲突为空',
  `f_conflict_reason` varchar(1024) NOT NULL DEFAULT '' COMMENT '状态为冲突时的一句话原因（结论相反或内容重复）；非冲突为空',
  `f_checked_at` datetime DEFAULT NULL COMMENT '最近一次通过冲突整理检查的时间；未确认或待检查为 NULL',
  `f_created_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `f_updated_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '最后修改时间',
  PRIMARY KEY (`f_id`),
  KEY `idx_status_project_updated` (`f_status`,`f_project_id`,`f_updated_at`),
  KEY `idx_project_id` (`f_project_id`),
  KEY `idx_requirement_id` (`f_requirement_id`),
  KEY `idx_cursor_id` (`f_cursor_id`),
  KEY `idx_status_checked` (`f_status`,`f_checked_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='编码经验，一条经验一行，确认后生效';

CREATE TABLE IF NOT EXISTS `t_requirement` (
  `f_id` bigint NOT NULL AUTO_INCREMENT COMMENT '自增主键',
  `f_project_id` bigint NOT NULL DEFAULT '0' COMMENT '所属项目 ID',
  `f_slug` varchar(191) NOT NULL DEFAULT '' COMMENT '项目内需求标识，如 .scratch 目录名或公司需求单号',
  `f_title` varchar(255) NOT NULL DEFAULT '' COMMENT '显示标题',
  `f_summary` varchar(1024) NOT NULL DEFAULT '' COMMENT '简要说明',
  `f_status` tinyint NOT NULL DEFAULT '1' COMMENT '需求状态:0=未知,1=进行中,2=已完成,3=已忽略',
  `f_source` tinyint NOT NULL DEFAULT '1' COMMENT '首次来源:0=未知,1=目录扫描,2=分支记录,3=人工新建',
  `f_manual_edited` tinyint NOT NULL DEFAULT '0' COMMENT '是否人工改过标题/说明/状态:0=否,1=是',
  `f_scratch_dirs` text NOT NULL COMMENT '扫描到的 .scratch 子目录绝对路径列表，JSON 字符串数组',
  `f_scratch_mtime` datetime DEFAULT NULL COMMENT '磁盘 .scratch 目录最近修改时间；无本地目录为 NULL',
  `f_created_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `f_updated_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '最后修改时间',
  PRIMARY KEY (`f_id`),
  UNIQUE KEY `uk_project_slug` (`f_project_id`,`f_slug`),
  KEY `idx_slug` (`f_slug`),
  KEY `idx_status_updated` (`f_status`,`f_updated_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='项目需求，聚合设计文档、对话、经验与发布记录';

CREATE TABLE IF NOT EXISTS `t_conversation_requirement` (
  `f_id` bigint NOT NULL AUTO_INCREMENT COMMENT '自增主键',
  `f_cursor_id` varchar(64) NOT NULL DEFAULT '' COMMENT 'Cursor 对话 id',
  `f_requirement_id` bigint NOT NULL DEFAULT '0' COMMENT '需求 ID',
  `f_source` tinyint NOT NULL DEFAULT '1' COMMENT '关联来源:0=未知,1=路径匹配,2=模型分析,3=人工指定,4=人工排除',
  `f_created_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `f_updated_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '最后修改时间',
  PRIMARY KEY (`f_id`),
  UNIQUE KEY `uk_cursor_req` (`f_cursor_id`,`f_requirement_id`),
  KEY `idx_req_source` (`f_requirement_id`,`f_source`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='对话关联的需求，支持人工指定与解绑防回填';

CREATE TABLE IF NOT EXISTS `t_plan_task` (
  `f_id` bigint NOT NULL AUTO_INCREMENT COMMENT '自增主键',
  `f_name` varchar(128) NOT NULL DEFAULT '' COMMENT '显示名，全局唯一',
  `f_desc` varchar(512) NOT NULL DEFAULT '' COMMENT '这条任务做什么，可空',
  `f_cron` varchar(128) NOT NULL DEFAULT '' COMMENT '6 段 cron，秒 分 时 日 月 周',
  `f_kind` tinyint NOT NULL DEFAULT '1' COMMENT '执行类型:1=python,2=shell',
  `f_script` varchar(1024) NOT NULL DEFAULT '' COMMENT '本机绝对路径',
  `f_args` varchar(1024) NOT NULL DEFAULT '' COMMENT '附加参数，按空白拆成 argv',
  `f_timeout_sec` int NOT NULL DEFAULT '1800' COMMENT '超时秒数，最少 60',
  `f_status` tinyint NOT NULL DEFAULT '1' COMMENT '状态:1=启用,2=停用',
  `f_created_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `f_updated_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '最后修改时间',
  PRIMARY KEY (`f_id`),
  UNIQUE KEY `uk_name` (`f_name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='计划任务：按 cron 在本机执行的 python 或 shell';

CREATE TABLE IF NOT EXISTS `t_plan_task_run` (
  `f_id` bigint NOT NULL AUTO_INCREMENT COMMENT '自增主键',
  `f_task_id` bigint NOT NULL DEFAULT '0' COMMENT '计划任务 ID；任务删了仍保留',
  `f_task_name` varchar(128) NOT NULL DEFAULT '' COMMENT '开始时的显示名快照',
  `f_kind` tinyint NOT NULL DEFAULT '1' COMMENT '开始时的执行类型:1=python,2=shell',
  `f_script` varchar(1024) NOT NULL DEFAULT '' COMMENT '开始时的脚本路径快照',
  `f_args` varchar(1024) NOT NULL DEFAULT '' COMMENT '开始时的附加参数快照',
  `f_trigger` tinyint NOT NULL DEFAULT '1' COMMENT '触发:1=到点,2=立即执行',
  `f_status` tinyint NOT NULL DEFAULT '1' COMMENT '状态:1=进行中,2=成功,3=失败,4=超时,5=已停止,6=跳过',
  `f_exit_code` int NOT NULL DEFAULT '0' COMMENT '进程退出码；没拉起来或跳过为 -1',
  `f_error` varchar(1024) NOT NULL DEFAULT '' COMMENT '跳过原因或起不来的原因',
  `f_output` mediumtext NOT NULL COMMENT 'stdout 和 stderr 按到达顺序合成，最多 256KB',
  `f_truncated` tinyint NOT NULL DEFAULT '0' COMMENT '输出是否截断:0=完整,1=已截断',
  `f_started_at` datetime(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) COMMENT '开始时间',
  `f_ended_at` datetime(3) DEFAULT NULL COMMENT '结束时间，没结束为 NULL',
  PRIMARY KEY (`f_id`),
  KEY `idx_task_started` (`f_task_id`,`f_started_at`),
  KEY `idx_started` (`f_started_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='任务记录：一条计划任务跑一次的结果';
