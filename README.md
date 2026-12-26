<h3><div align="center">mihomo 镜像</div>

---

<div align="center">
  <img src="https://img.shields.io/github/last-commit/daitcl/mihomo" alt="最后提交">
  <img src="https://img.shields.io/github/actions/workflow/status/daitcl/mihomo/docker-build.yml" alt="构建状态">
  <a href="https://github.com/daitcl/mihomo/blob/main/License">
    <img src="https://img.shields.io/badge/License-MIT-yellow?style=flat-square" alt="MIT许可证">
  </a>
 <a href="https://hub.docker.com/r/daitcl/mihomo">
   <img src="https://img.shields.io/docker/pulls/daitcl/mihomo" alt="Docker Hub Pulls">
 </a>
  <a href="https://github.com/daitcl/mihomo/pkgs/container/mihomo">
    <img src="https://img.shields.io/badge/GHCR.io-Package-blue?logo=github" alt="GHCR Package">
  </a>
</div>

mihomo 是一个基于 Clash 核心的代理工具镜像，集成了 Metacubexd 管理面板，提供强大的代理功能和直观的 Web 管理界面。

---

## 🚀 快速上手（30 秒）

1. **准备订阅链接**：从机场/订阅服务商获取订阅 URL（形如 `https://example.com/sub?token=xxx`）。免费订阅可网上自行搜索。
2. **创建网络并运行容器**：

```bash
docker network create clash-net
docker run -d --name mihomo --restart always --network clash-net \
  -p 7890:7890 -p 7891:7891 -p 7892:7892 -p 7893:7893 -p 7894:7894 \
  -p 9090:9090 -p 8080:8080 \
  -e SUBSCRIBE_URL="你的订阅链接" \
  -e TZ=Asia/Shanghai \
  daitcl/mihomo:latest
```

3. **访问面板**：浏览器打开 `http://<服务器IP>:8080`，登录后即可切换节点、查看流量。

> 提示：你将 v 换成上一步拿到的实际版本号，避免使用 `latest` 时可固定版本，例如 `docker pull daitcl/mihomo:v1.19.25`。

---

## 🔌 环境变量说明

| 变量 | 默认值 | 说明 |
|---|---|---|
| `SUBSCRIBE_MODE` | `auto` | 订阅模式：`auto` 自动判断（设置了任一 `SUBSCRIBE_URL_N` 即多订阅，否则单订阅）、`single` 强制单订阅、`multi` 强制多订阅 |
| `SUBSCRIBE_URL` | 单订阅必填 | 单订阅链接，格式 `https://...`，容器会用它生成 `proxy-providers` 配置 |
| `SUBSCRIBE_NAME` | `default` | 单订阅在配置中的名称，建议使用英文字母/数字（不能有空格或特殊字符）；留空或为 `default` 时使用 `main`（`default` 是 mihomo 保留的提供者名） |
| `SUBSCRIBE_URL_1..20` | 空 | 多订阅链接，从 `_1` 开始编号，最多 20 个；设置任意一个即自动启用多订阅模式 |
| `SUBSCRIBE_NAME_1..20` | `subN` | 第 N 个订阅在配置中的名称；留空或为 `default` 时使用 `subN`，重名时自动追加 `_2`、`_3` 后缀 |
| `SUBSCRIBE_PREFIX_1..20` | 空 | 可选：第 N 个订阅的节点名前缀（写入 `override.additional-prefix`），用于区分不同订阅的同名节点 |
| `CLASH_SECRET` | 空 | 外部控制器（9090 端口）的访问密钥；**设置后访问面板也需要输入** |
| `LOG_LEVEL` | `info` | mihomo 日志级别，可设为 `silent` 关闭大部分日志 |
| `TZ`（非脚本） | `Asia/Shanghai` | 时区，供容器内 `tzdata` 使用 |

---

## 🐳 拉取镜像

```bash
# Docker Hub
docker pull daitcl/mihomo:latest
# GitHub Container Registry
docker pull ghcr.io/daitcl/mihomo:latest
```

> 建议固定版本（如 `docker pull daitcl/mihomo:vX.Y.Z`）以保证行为可预期，`latest` 跟随最新构建。

---

## 🏗 支持的平台 / 架构

镜像为**多架构清单（manifest list）**，`docker pull` 时会按宿主机架构自动选择对应镜像，无需手动指定：

| 平台 | 架构 | 典型设备 | mihomo 内核资源 |
|---|---|---|---|
| `linux/amd64` | x86-64 | 绝大多数 x86 服务器 / NAS / 软路由 | `mihomo-linux-amd64-compatible-*.gz` |
| `linux/arm64` | ARMv8 64 位 | 树莓派 3/4/5（64 位系统）、ARM 服务器、Oracle 云 A1 | `mihomo-linux-arm64-*.gz` |
| `linux/arm/v7` | ARMv7 32 位 | 树莓派 2/3/4（32 位系统）、多数 ARM 路由器 / 电视盒子 | `mihomo-linux-armv7-*.gz` |
| `linux/arm/v6` | ARMv6 32 位 | 树莓派 1 / Zero、部分老旧 ARM 设备 | `mihomo-linux-armv6-*.gz` |
| `linux/ppc64le` | PowerPC 64 位小端 | IBM POWER / 部分云主机 | `mihomo-linux-ppc64le-*.gz` |
| `linux/riscv64` | RISC-V 64 位 | RISC-V 开发板 / 云实例 | `mihomo-linux-riscv64-*.gz` |
| `linux/s390x` | IBM Z 大型机 | IBM Z / LinuxONE | `mihomo-linux-s390x-*.gz` |

说明：

- 未提供 `linux/386`（32 位 x86）、`linux/loong64`、`linux/mips*`：运行时基础镜像 `caddy:2-alpine` 没有这些架构的官方镜像（Alpine 有 386，但 Caddy 官方不发布 386），因此无法直接构建；这些平台需自行替换 Caddy 为 Nginx 等方式单独构建。
- 若 `docker pull` 报 `no matching manifest for linux/xxx`，说明目标架构不在上表内。
- 指定架构拉取（用于验证或在模拟环境中运行）：

```bash
docker pull --platform linux/arm/v7 daitcl/mihomo:latest
```

- 每个架构的镜像内都会按目标架构下载对应的 mihomo 内核与 Caddy（多阶段构建中内核阶段在目标架构下执行，前端产物与架构无关，只构建一次）。
- 内存：32 位 ARM 设备（`arm/v6`、`arm/v7`）建议至少有 128 MB 可用内存；内核与规则集为内存敏感型，内存过小的设备可通过手动配置精简规则集。

**English:** The image is a multi-architecture manifest list, so `docker pull` automatically selects the image matching the host architecture. Supported platforms: `linux/amd64` (x86-64), `linux/arm64` (ARMv8 64-bit), `linux/arm/v7` (32-bit ARMv7, most Raspberry Pi / ARM routers), `linux/arm/v6` (ARMv6, Raspberry Pi 1 / Zero), `linux/ppc64le`, `linux/riscv64` and `linux/s390x`. `linux/386`, `linux/loong64` and `linux/mips*` are not provided because the base `caddy:2-alpine` image has no official build for them. Use `docker pull --platform linux/arm/v7 daitcl/mihomo:latest` to pull a specific architecture explicitly.

---

## 📦 单容器运行方式（详细）

```bash
# 创建容器网络
docker network create clash-net

# 启动容器
docker run -d \
  --name mihomo \
  --restart always \
  --network clash-net \
  -p 7890:7890 \
  -p 7891:7891 \
  -p 7892:7892 \
  -p 7893:7893 \
  -p 7894:7894 \
  -p 9090:9090 \
  -p 8080:8080 \
  -e TZ=Asia/Shanghai \
  -e LOG_LEVEL=silent \
  -e CLASH_SECRET="" \
  -e SUBSCRIBE_URL="your_subscribe_url" \
  -e SUBSCRIBE_NAME="your_subscribe_name" \
  -v "$(pwd)/clash-config:/root/.config/mihomo" \
  -v "$(pwd)/metacubexd-config:/config/caddy" \
  --health-cmd "curl -f http://localhost:9090" \
  --health-interval 30s \
  --health-timeout 10s \
  --health-retries 3 \
  daitcl/mihomo:latest
```

**参数说明：**

- `-p 7890:7890` — HTTP 代理端口
- `-p 7891:7891` — SOCKS5 代理端口
- `-p 7892:7892` — 混合端口（HTTP+SOCKS5）
- `-p 7893:7893` — REDIR 端口
- `-p 7894:7894` — TPROXY 端口
- `-p 9090:9090` — Clash 外部控制 API
- `-p 8080:8080` — Metacubexd Web UI
- `-v $(pwd)/clash-config:/root/.config/mihomo` — **持久化** mihomo 配置/订阅（首次为空目录时自动生成 config.yaml）
- `-v $(pwd)/metacubexd-config:/config/caddy` — **持久化**面板数据（Caddy 数据目录）

---

## 🧩 docker-compose.yml 使用方式

### 方式一：直接用仓库自带的 compose 文件

```bash
# 克隆并进入目录
git clone https://github.com/daitcl/mihomo.git
cd mihomo

# 修改 docker-compose.yml 中的 SUBSCRIBE_URL
# （或复制一份另用）
sed -i 's|your_subscribe_url|你的订阅链接|' docker-compose.yml

# 启动
docker-compose up -d
```

### 方式二：创建你自己的 compose 文件

```yaml
version: '3.8'

services:
  mihomo:
    container_name: mihomo
    image: daitcl/mihomo:latest
    restart: always
    environment:
      # 核心配置
      - TZ=Asia/Shanghai
      - LOG_LEVEL=silent
      - CLASH_SECRET=
      - SUBSCRIBE_URL=your_subscribe_url
      - SUBSCRIBE_NAME=your_subscribe_name
      # 多订阅：取消注释并填写 SUBSCRIBE_URL_1..N（N 最多 20），
      # 设置了任一 SUBSCRIBE_URL_N 即自动切换为多订阅（忽略上面的单订阅变量）
      # - SUBSCRIBE_MODE=auto            # auto（默认）/ single / multi
      # - SUBSCRIBE_URL_1=https://example.com/sub?token=aaa
      # - SUBSCRIBE_NAME_1=airport1
      # - SUBSCRIBE_URL_2=https://example.org/sub?token=bbb
      # - SUBSCRIBE_NAME_2=airport2
      # - SUBSCRIBE_PREFIX_2="[机场2] "  # 可选：给该订阅节点名加前缀
    ports:
      - "7890:7890"  # HTTP代理
      - "7891:7891"  # SOCKS5代理
      - "7892:7892"  # 混合代理
      - "7893:7893"  # TPROXY
      - "7894:7894"  # REDIR
      - "9090:9090"  # Clash控制API
      - "8080:8080"  # Metacubexd Web UI
    healthcheck:
      test: ["CMD", "curl", "-f", "http://localhost:9090"]
      interval: 30s
      timeout: 10s
      retries: 3
    volumes:
      - ./clash-config:/root/.config/mihomo  # Clash配置文件目录
      - ./metacubexd-config:/config/caddy    # Metacubexd配置目录
      # - /etc/timezone:/etc/timezone:ro       # 共享主机时区
      # - /etc/localtime:/etc/localtime:ro
    # 如需启用TUN模式，取消以下注释
    # cap_add:
    #   - NET_ADMIN
    # devices:
    #   - /dev/net/tun:/dev/net/tun
    networks:
      - clash-net

networks:
  clash-net:
    driver: bridge
```

> 若容器网络 `clash-net` 不存在，`docker-compose up -d` 会自动创建（compose 会管理声明的网络）。单独使用 `docker network create` 仅用于 `docker run` 场景。

## 📡 多个订阅链接的使用

容器支持在**运行时**通过环境变量选择单订阅或多订阅，无需手动编辑配置文件：

- **单订阅**（默认）：设置 `SUBSCRIBE_URL`（可选 `SUBSCRIBE_NAME`）。
- **多订阅**：设置 `SUBSCRIBE_URL_1`、`SUBSCRIBE_URL_2` …（可选 `SUBSCRIBE_NAME_N`、`SUBSCRIBE_PREFIX_N`）。`SUBSCRIBE_MODE=auto`（默认）下，只要设置了任意一个 `SUBSCRIBE_URL_N` 就自动切换为多订阅，并忽略 `SUBSCRIBE_URL`。
- **显式指定模式**：`SUBSCRIBE_MODE=single` 强制单订阅、`SUBSCRIBE_MODE=multi` 强制多订阅、`SUBSCRIBE_MODE=auto` 自动判断（默认）。

### 方式一：多订阅环境变量（推荐）

`docker run` 示例（在原有命令基础上替换订阅相关变量）：

```bash
docker run -d --name mihomo --restart always --network clash-net \
  -p 7890:7890 -p 7891:7891 -p 7892:7892 -p 7893:7893 -p 7894:7894 \
  -p 9090:9090 -p 8080:8080 \
  -e SUBSCRIBE_URL_1="https://example.com/sub?token=aaa" \
  -e SUBSCRIBE_NAME_1="airport1" \
  -e SUBSCRIBE_URL_2="https://example.org/sub?token=bbb" \
  -e SUBSCRIBE_NAME_2="airport2" \
  -e SUBSCRIBE_PREFIX_2="[机场2] " \
  -e TZ=Asia/Shanghai \
  daitcl/mihomo:latest
```

`docker-compose.yml` 示例（映射写法可避免前缀末尾空格被 YAML 裁剪）：

```yaml
    environment:
      TZ: Asia/Shanghai
      LOG_LEVEL: silent
      CLASH_SECRET: your_clash_secret
      SUBSCRIBE_URL_1: "https://example.com/sub?token=aaa"
      SUBSCRIBE_NAME_1: airport1
      SUBSCRIBE_URL_2: "https://example.org/sub?token=bbb"
      SUBSCRIBE_NAME_2: airport2
      SUBSCRIBE_PREFIX_2: "[机场2] "
```

生成规则：

- 第 N 个订阅的提供者名称取 `SUBSCRIBE_NAME_N`，留空或为 `default` 时使用 `subN`；若与已有名称重复，自动追加 `_2`、`_3` 等后缀。节点缓存文件为 `./providers/provider-N.yaml`。
- 设置了 `SUBSCRIBE_PREFIX_N` 时，会写入该提供者的 `override.additional-prefix`，给该订阅的全部节点名加上前缀。
- `SUBSCRIBE_MODE=multi` 但只设置了 `SUBSCRIBE_URL` 时，会把它当作一个订阅处理（提供者名沿用 `SUBSCRIBE_NAME`，留空/`default` 时为 `main`）。
- 模板中 `proxy-groups` 的地区分组（香港/台湾/日本/美国/新加坡等）、`自动选择`、`全部节点` 使用了 `include-all: true`，会自动包含所有 `proxy-providers` 的节点，无需修改分组即可同时使用多个订阅。
- 如需只让某个分组使用指定订阅，或进一步自定义 `filter` / `exclude-filter`，可编辑首次生成的 `./clash-config/config.yaml`（见方式二）。

### 方式二：手动编辑 config.yaml（高级自定义）

如果需要对每个订阅单独配置 `filter`、`exclude-filter`、`header`、`proxy` 等模板未覆盖的选项，可以挂载 `./clash-config/config.yaml` 手动维护：

1. **首次启动生成配置**：按上文任一方式启动容器（需挂载 `./clash-config:/root/.config/mihomo`），容器会自动生成 `config.yaml`。
2. **停止容器**：`docker stop mihomo`（或 `docker-compose down`）。
3. **编辑 `./clash-config/config.yaml`**：把 `proxy-providers` 改为多个条目（示例见下）。建议为每个提供者指定不同的 `path`（或省略该字段，由 mihomo 按 URL 哈希自动命名），显式指定的路径需位于 mihomo 配置目录（`/root/.config/mihomo`）内。
4. **校验配置**：

```bash
docker run --rm --entrypoint mihomo \
  -v "$(pwd)/clash-config:/root/.config/mihomo" \
  daitcl/mihomo:latest -d /root/.config/mihomo -t
```

5. **重启容器**：`docker restart mihomo`。
6. **在面板确认**：打开 `http://<服务器IP>:8080`，在「代理提供者 / Providers」页面可分别看到各订阅，并可单独点击更新。

手动配置示例：

```yaml
proxy-providers:
  airport1:
    type: http
    url: "https://example.com/sub?token=aaa"
    path: ./providers/airport1.yaml
    interval: 86400
    health-check:
      enable: true
      url: "https://www.gstatic.com/generate_204"
      interval: 300

  airport2:
    type: http
    url: "https://example.org/sub?token=bbb"
    path: ./providers/airport2.yaml
    interval: 86400
    health-check:
      enable: true
      url: "https://www.gstatic.com/generate_204"
      interval: 300
    # 可选：给节点名加前缀，避免与其它订阅的节点重名（面板中更易区分）
    override:
      additional-prefix: "[机场2] "
```

只让某个分组使用指定订阅，可改用 `use:`：

```yaml
  - name: 机场2专用
    type: select
    use:
      - airport2
    filter: "(?i)港|hk|日本|jp|新加坡|sg|美|us"
```

### 注意事项

- 只要挂载目录中已存在 `config.yaml`，容器启动时就不会再用环境变量（`SUBSCRIBE_*`）重新生成配置；修改环境变量后需先删除旧的 `config.yaml`（或直接编辑该文件）再重启容器。
- 容器启动日志会打印当前订阅模式与各提供者名称（`订阅模式: 多订阅（2 个）`、`订阅名称: airport1, airport2`），可用于确认配置是否生效。
- 多个订阅会各自按 `interval`（秒）定时更新，也可在面板单独更新，或调用 API：
  `curl -X PUT http://<IP>:9090/providers/proxies/airport1`（设置了 `CLASH_SECRET` 时需加 `-H "Authorization: Bearer <secret>"`；经 8080 面板访问时路径为 `/api/providers/proxies/airport1`）。
- 不同订阅存在同名节点时，建议通过 `SUBSCRIBE_PREFIX_N`（或手动配置中的 `override.additional-prefix` / `override.proxy-name`）加以区分，避免面板中同名节点难以分辨。
- 订阅节点较多时，健康检查与测速会相应变慢；可在手动配置中通过 provider 或分组的 `filter` / `exclude-filter` 只保留需要的节点。

**English:** The container supports choosing single- or multi-subscription mode at runtime via environment variables. Single mode uses `SUBSCRIBE_URL` / `SUBSCRIBE_NAME`; multi mode uses `SUBSCRIBE_URL_1..20` / `SUBSCRIBE_NAME_1..20` / `SUBSCRIBE_PREFIX_1..20`. With the default `SUBSCRIBE_MODE=auto`, setting any `SUBSCRIBE_URL_N` switches to multi mode automatically; use `SUBSCRIBE_MODE=single` or `multi` to force a mode. The entrypoint generates the `proxy-providers` block at first start (provider N uses `SUBSCRIBE_NAME_N` or `subN`, cache path `./providers/provider-N.yaml`, optional node-name prefix via `SUBSCRIBE_PREFIX_N`), and groups using `include-all: true` automatically include nodes from all providers. For advanced per-provider options (such as `filter` or `exclude-filter`), you can still mount and edit `./clash-config/config.yaml` manually as described above; note that an existing `config.yaml` is never overwritten.

---

## 🛠 使用技巧

- **切换订阅**：修改 `SUBSCRIBE_*` 环境变量后删除 `./clash-config/config.yaml` 并重建/重启容器；或直接编辑挂载目录内的 `config.yaml`。
- **修改自定义规则**：编辑挂载目录 `/root/.config/mihomo` 下的 `config.yaml`（首次由模板生成的）。注意：模板只在配置不存在时生效。
- **重启生效**：配置文件改动后 `docker restart mihomo`。

## ⚠️ 常见问题

- **面板打不开**：检查 `8080` 端口是否映射，`docker logs mihomo` 查看 Caddy 日志。
- **订阅配置无效**：确认 `SUBSCRIBE_URL`（或 `SUBSCRIBE_URL_N`）格式（以 `https://` 开头），若订阅含特殊字符请 URL 编码；查看容器启动日志确认识别到的订阅模式与名称。
- **节点不显示**：节点来自订阅，URL 错误或墙外时 `proxy-providers` 拉取会失败，查看 mihomo 日志确认。
- **TUN 模式**：启用 TUN 后，宿主机需 `NET_ADMIN` 权限并挂载 `/dev/net/tun` 设备，取消 compose 中注释即可。

---

>
> 仓库地址：https://github.com/daitcl/mihomo
>
> 作者：[daitcl](https://www.daitcc.top/)
>
> 项目源码：[mihomo](https://github.com/MetaCubeX/mihomo) | [Metacubexd](https://github.com/MetaCubeX/metacubexd)
>
> 协议：[MIT](License)
> 

### 📄 许可证

>
>协议：[MIT](License) — 允许任何人自由使用、复制、修改、合并、发布、分发、再授权和/或销售软件的副本，前提是保留原始版权声明和许可声明。
>
>免责声明：软件按“原样”提供，不附带任何明示或暗示的保证，包括但不限于适销性、特定用途适用性和非侵权的保证。在任何情况下，作者或版权持有人均不对任何索赔、损害或其他责任负责，无论是在合同诉讼、侵权诉讼或其他诉讼中，由于软件或软件的使用或其他交易引起的。
>

### 🔗 来找我

- **CSDN**：[daitcl的博客](https://blog.csdn.net/qq_39538318) — csdn、技术文章和教程
- **GitHub**：[@daitcl](https://github.com/daitcl) —  个人代码仓库（**gitee/gitcode**同名同步）
- **爱发电**：[爱发电主页](https://ifdian.net/a/daitcc) — 欢迎支持、分享或合作
- **个人主页**：[daitcc.top](https://www.daitcc.top) — 个人主页、技术文章和教程
- **邮箱**：daitcctop@163.com — 欢迎交流、指正或闲聊
- **微信公众号**：扫一扫下方二维码，关注公众号获取更新推送  
  <img src="https://raw.gitcode.com/daitcl/picgo/raw/main/wechat_qrcode.jpg" alt="微信公众号二维码" width="150" />

### ☕ 支持与鼓励

>
> 如果代码对你有所启发，或者单纯想请我喝杯咖啡，可以通过下方的 **爱发电** 或者 **支付宝/微信赞赏码** 来支持我创作。每一份鼓励都是我持续创作的动力。
>

- **爱发电**：[赞助作者](https://ifdian.net/a/daitcc) — 点击链接即可支持  
  <img src="https://raw.gitcode.com/daitcl/picgo/raw/main/ifdian.png" alt="爱发电" width="150" />
  
- **支付宝赞赏**：扫一扫下方二维码  
  <img src="https://raw.gitcode.com/daitcl/picgo/raw/main/alipay.png" alt="支付宝收款码" width="150" />      

- **微信赞赏**：扫一扫下方二维码  
  <img src="https://raw.gitcode.com/daitcl/picgo/raw/main/wechatpay.png" alt="微信赞赏码" width="150" />

>“独行快，众行远。” 感谢你的每一次阅读、点赞和分享。  
>期待在技术道路上，与你并肩前行。

### 💖 赞助项目与赞助者

#### 赞助者名单

| 赞助者   | 赞助项目   | 档位   | 渠道       |
| :------: | :------: | :------: | :------: |
| E*n | ☕ 咖啡基金 |  赞助者 | 微信 |
|  |    |    |    |
|  |    |    |    |

> “独行快，众行远。” 感谢以上朋友的每一次支持。
