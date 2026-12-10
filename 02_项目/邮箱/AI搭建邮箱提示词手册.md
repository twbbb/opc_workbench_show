# 用 AI 搭建个人域名邮箱（收验证码版）Agent 执行手册

把下方参数填好后，将整份文档发给具备本机终端与 SSH 能力的 Coding Agent（Cursor / Claude Code / Codex / Antigravity 等）按序执行。

## 参数

- `SSH_ALIAS`：本机 `~/.ssh/config` 中可免密登录目标 Linux VPS 的别名（例：`myvps`）
- `MAIL_DOMAIN`：收验证码用的邮箱域名，推荐使用子域名（例：`mail.example.com`）
- `MX_HOST`：邮件服务器主机名（例：`mx.example.com`）
- `TXY_SECRETID` / `TXY_SECRETKEY` *(可选，腾讯云自动闸门)*：本机环境变量中的最小权限 CAM 子用户密钥（仅含 DNSPod 与轻量防火墙权限）

## 核心约定

1. **实测驱动**：所有架构（`ARCH`）、运行用户（`RUN_USER`）、公网 IP（`VPS_IP`）与现有 Web 服务状态，均以 Step 1 实测命令输出为准，并在后续步骤动态代入。
2. **隔离与基线**：在 Step 1 记录服务器原有 80/443 站点的基准 HTTP 状态码（`baseline`）；后续新增独立的 Nginx 站点配置与 systemd 单元，每步验收均复核 `baseline` 一致。
3. **凭据边界**：随机生成的管理员与邮箱密码写入本机 `0600` 凭据目录，经 `stdin` 传入远端命令；终端与对话回复仅输出凭据文件路径。
4. **闸门路由**：命中「闸门」时按以下二选一分支执行：
   - **自动分支（腾讯云）**：环境变量存在 `TXY_SECRETID` 与 `TXY_SECRETKEY` 且用户明确授权时，用 Python 标准库实现 TC3-HMAC-SHA256 签名，先查后改幂等调用 DNSPod / Lighthouse API。
   - **手动分支**：其余情况输出精确变更表并停止，待用户回复生效后再继续。

---

## 执行步骤

### Step 1：只读体检、交叉编译与本地配置校验

1. 通过 `ssh <SSH_ALIAS>` 执行只读探查，采集并记录：`uname -m`（推导 `GOARCH`）、可用内存与磁盘、公网 IP（`VPS_IP`）、监听端口（`ss -tulpn`）、现有 `/etc/nginx/sites-enabled/` 与原有站点 `baseline` 状态码、当前非 root 账号（`RUN_USER`）、主机防火墙（`iptables -L INPUT -n` / `ufw status`）。若 25 端口已被其他邮件服务占用，立即停止并向用户汇报。
2. 在本机克隆 `https://github.com/mjl-/mox`，按实测 `GOARCH` 静态交叉编译（`GOOS=linux GOARCH=<GOARCH> CGO_ENABLED=0 go build -o mox-linux-<GOARCH> .`），用 `file` 校验目标架构。
3. 参照文末「配置模板」生成 `mox.conf` 与 `domains.conf`（Tab 缩进、代入实测 `RUN_USER` 与 `VPS_IP`），在本机临时目录配 7 天自签证书执行 `mox config test`。

**完成标准（输出绿灯证据）**：贴出体检事实表、`file` 产物架构输出、`mox config test` 的 `config OK` 输出。随后执行 **闸门 1**：
- **闸门 1 目标**：DNS 存在 `A <MX_HOST> -> <VPS_IP>`（保持原有 MX 不变）；云防火墙已放行入站 TCP `25`、`80`、`443`、`993`（按需加 `465`）。按「闸门路由」执行后进入 Step 2。

---

### Step 2：部署 Mox 基础服务与账号初始化

1. 执行 `dig +short A <MX_HOST>` 确认返回 `<VPS_IP>`；核对主机防火墙放行 TCP `25`、`465`、`993`。
2. 在 VPS 创建 `/home/<RUN_USER>/mox/{config/tls,data}`，上传交叉编译二进制至 `/home/<RUN_USER>/mox/mox`（`chmod 755`），并生成 7 天临时自签证书落盘至 `config/tls/{fullchain,privkey}.pem`（`chmod 600`）。
3. 在本机生成 20 位含大小写字母与数字的强密码，分别写入本机安全目录的 `admin-password` 与 `me-password`（`chmod 600`）。
4. 上传 `mox.conf` 与 `domains.conf` 至 `config/`（`chmod 600`），在 VPS 跑通 `mox config test`；经 `stdin` 执行 `mox setadminpassword` 与 `mox setaccountpassword me`。
5. 按文末模板写入 `/etc/systemd/system/mox.service`，执行 `systemctl daemon-reload && systemctl enable --now mox`。

**完成标准（输出绿灯证据）**：
- `dig +short A <MX_HOST>` 返回 `<VPS_IP>`。
- `systemctl is-active mox` 为 `active`，且 `ps -eo user,args | grep mox` 中工作子进程归属 `<RUN_USER>`。
- 从本机探测 `<VPS_IP>:25` 返回 `220 <MX_HOST> ESMTP mox`，`<VPS_IP>:993` 返回 IMAP greeting，`<VPS_IP>:18081` 超时或被拒。
- 原有站点 `baseline` HTTP 状态码与 Step 1 一致。

---

### Step 3：配置独立 Nginx 反代与 Certbot 公信证书

1. 在 VPS 安装 `certbot` 与（若未安装）`nginx`，创建 `/var/www/certbot`。
2. 新增独立站点 `/etc/nginx/sites-available/<MX_HOST>.conf` 并软链至 `sites-enabled/`，先只启用 80 端口块放行 `/.well-known/acme-challenge/`，`nginx -t && systemctl reload nginx`。
3. 执行 `certbot certonly --webroot -w /var/www/certbot -d <MX_HOST> --non-interactive --agree-tos --register-unsafely-without-email`。
4. 按文末模板安装 `/etc/letsencrypt/renewal-hooks/deploy/mox-reload.sh`（`chmod 755`），手动运行一次同步证书至 `config/tls/`（属主 `<RUN_USER>`、权限 `0600`）并重载 Nginx、重启 Mox；随后执行 `sudo certbot renew --dry-run`。
5. 在 `<MX_HOST>.conf` 补全 443 ssl 块反代 `/mail/` 至 `http://127.0.0.1:18080/mail/`，`nginx -t && systemctl reload nginx`。

**完成标准（输出绿灯证据）**：
- `openssl s_client -connect <MX_HOST>:993 -servername <MX_HOST>` 返回 `Verify return code: 0 (ok)` 且签发方含 `Let's Encrypt`。
- `sudo certbot renew --dry-run` 返回成功。
- `curl -sI https://<MX_HOST>/mail/`（默认严格 TLS 校验）返回 HTTP `200`，且通过 Webmail API 凭 `me-password` 登录返回 `200` 无 error。
- 原有站点 `baseline` HTTP 状态码与 Step 1 一致。随后执行 **闸门 2**：
  - **闸门 2 目标**：DNS 存在 `MX <MAIL_DOMAIN> -> 10 <MX_HOST>.`，且原有 `TXT`（SPF/DKIM/DMARC）记录保持原样。按「闸门路由」执行后进入 Step 4。

---

### Step 4：端到端收验证码验收与交付速查卡

1. 执行 `dig +short MX <MAIL_DOMAIN>` 确认返回 `10 <MX_HOST>.`。
2. 请用户从任意外部邮箱（QQ 邮箱 / Gmail）分别向 `me@<MAIL_DOMAIN>` 与未定义别名 `test-code@<MAIL_DOMAIN>` 发送测试邮件，并告知首次发件人存在默认 15 秒反垃圾延迟。
3. 待用户发出 20 秒后，检索 `journalctl -u mox` 确认两封邮件均出现 `incoming message delivered`（公网 25 端口 STARTTLS 入箱），并经 IMAPS（`<MX_HOST>:993`）只读查验两封邮件均在 `INBOX`。
4. 输出用户日常速查卡：Webmail 地址、客户端 IMAPS 配置（主机 `<MX_HOST>`、端口 `993`、SSL/TLS）、SSH 隧道开管理后台命令（`ssh -L 18081:127.0.0.1:18081 <SSH_ALIAS>`），以及本机密码文件路径。

**完成标准（输出绿灯证据）**：`dig` 输出、两封测试邮件的 `incoming message delivered` 日志行、IMAPS 收件箱查验结果与速查卡全部交付。

---

## 参考（按需查阅）

### 关键约束

- **sconf 格式**：`mox.conf` 与 `domains.conf` 严格使用 Tab 缩进，注释独占一行，字符串保持裸文本。
- **自动降权**：Mox v0.0.2+ 采用 `ForkExecUnprivileged`，systemd 以 root 启动绑低端口后自动降权为 `mox.conf` 中 `User` 指定的普通用户子进程。
- **防队列堆积**：静态配置设 `NoOutgoingDMARCReports: true` 与 `NoOutgoingTLSReports: true`。
- **Nginx 反代头**：在 `location /mail/` 内显式写齐 `Host localhost`、`X-Real-IP $remote_addr`、`X-Forwarded-For $proxy_add_x_forwarded_for`、`X-Forwarded-Proto https`，配 `proxy_buffering off`、`proxy_read_timeout 3600s`（SSE 长连接）与 `client_max_body_size 32m`；Nginx 1.28+ 使用独立一行 `http2 on;`。
- **可选外发中继**：出站 25 端口受限时，在 `mox.conf` 的 `Transports` 配 465 TLS 中继（个人推荐 Resend / Brevo / SMTP2GO；腾讯云 SES 个人实名账号禁 SMTP），并在 `Auth.Mechanisms` 显式列出 `PLAIN` 与 `LOGIN`。

### 配置模板

#### `mox.conf`（Tab 缩进）

```sconf
DataDir: ../data
LogLevel: info
User: <RUN_USER>
NoFixPermissions: true
Hostname: <MX_HOST>
NoOutgoingDMARCReports: true
NoOutgoingTLSReports: true
AdminPasswordFile: adminpasswd

Postmaster:
	Account: me
	Mailbox: Postmaster

Listeners:
	public:
		IPs:
			- 0.0.0.0
		NATIPs:
			- <VPS_IP>
		TLS:
			KeyCerts:
				-
					CertFile: tls/fullchain.pem
					KeyFile: tls/privkey.pem
		SMTP:
			Enabled: true
			Port: 25
		Submissions:
			Enabled: true
			Port: 465
		IMAPS:
			Enabled: true
			Port: 993
	internal:
		IPs:
			- 127.0.0.1
		Hostname: <MX_HOST>
		WebmailHTTP:
			Enabled: true
			Port: 18080
			Path: /mail/
			Forwarded: true
		AdminHTTP:
			Enabled: true
			Port: 18081
			Path: /admin/
```

#### `domains.conf`（Tab 缩进）

```sconf
Domains:
	<MAIL_DOMAIN>: nil

Accounts:
	me:
		Domain: <MAIL_DOMAIN>
		Destinations:
			me@<MAIL_DOMAIN>: nil
			@<MAIL_DOMAIN>: nil
```

#### `mox.service`

```ini
[Unit]
Description=Mox Mail Server
After=network-online.target
Wants=network-online.target

[Service]
UMask=007
LimitNOFILE=65535
Type=simple
WorkingDirectory=/home/<RUN_USER>/mox
ExecStart=/home/<RUN_USER>/mox/mox -config /home/<RUN_USER>/mox/config/mox.conf serve
ExecStop=/home/<RUN_USER>/mox/mox -config /home/<RUN_USER>/mox/config/mox.conf stop
Restart=always
RestartSec=5s
NoNewPrivileges=yes
CapabilityBoundingSet=CAP_SETUID CAP_SETGID CAP_NET_BIND_SERVICE CAP_CHOWN CAP_FSETID CAP_DAC_OVERRIDE CAP_DAC_READ_SEARCH CAP_FOWNER CAP_KILL

[Install]
WantedBy=multi-user.target
```

#### `/etc/letsencrypt/renewal-hooks/deploy/mox-reload.sh`

```bash
#!/usr/bin/env bash
set -euo pipefail
LIVE="/etc/letsencrypt/live/<MX_HOST>"
DST="/home/<RUN_USER>/mox/config/tls"

install -d -m 700 -o <RUN_USER> -g <RUN_USER> "$DST"
install -m 600 -o <RUN_USER> -g <RUN_USER> "$LIVE/fullchain.pem" "$DST/fullchain.pem"
install -m 600 -o <RUN_USER> -g <RUN_USER> "$LIVE/privkey.pem" "$DST/privkey.pem"

nginx -t && systemctl reload nginx
systemctl restart mox
```
