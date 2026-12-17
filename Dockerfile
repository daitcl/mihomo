# syntax=docker/dockerfile:1.7

# ========== 第一阶段：构建 Metacubexd 前端 ==========
# 前端产物与目标架构无关，使用 BUILDPLATFORM 在本机构建，避免 QEMU 模拟拖慢速度
FROM --platform=$BUILDPLATFORM node:22-alpine AS frontend-builder

ARG METACUBEXD_VERSION
ENV PNPM_HOME="/pnpm"
ENV PATH="$PNPM_HOME:$PATH"
ENV HUSKY="0"
ENV NODE_OPTIONS="--max_old_space_size=4096"

WORKDIR /build

# 安装构建工具和 pnpm
RUN apk update && apk add --no-cache git curl python3 make g++ \
    && corepack enable \
    && corepack prepare pnpm@latest --activate

# 克隆指定版本的 Metacubexd 源码
# 注意：源码通过 git clone 获取，构建上下文中不存在 pnpm-lock.yaml，
# 因此不能在此之前 COPY 依赖清单，否则会因 "/pnpm-lock.yaml": not found 失败
RUN echo "正在克隆 MetaCubeX/metacubexd 版本: ${METACUBEXD_VERSION}" \
    && git clone -b ${METACUBEXD_VERSION} --depth 1 https://github.com/MetaCubeX/metacubexd.git . \
    || (echo "克隆失败，尝试使用 main 分支..." && git clone --depth 1 https://github.com/MetaCubeX/metacubexd.git .)

# 安装依赖并构建静态资源（兼容 Metacubexd 三个时期的工程结构）
# - 新版 monorepo（v1.265.x+，含 packages/ui）：pnpm --filter @metacubexd/ui generate -> packages/ui/.output/public
# - 中期 Nuxt 单包（如 v1.234.x ~ v1.251.x，含 generate 脚本）：pnpm generate -> .output/public
# - 早期 Vite 单包（如 v1.195.x ~ v1.218.x）：pnpm build -> dist
# 这样同一份 Dockerfile 既能构建当前版本，也能回编历史版本的多架构镜像
RUN set -eux; \
    echo "安装依赖..."; \
    pnpm install --frozen-lockfile --ignore-scripts; \
    echo "构建静态资源..."; \
    if [ -f /build/packages/ui/package.json ]; then \
      pnpm --filter @metacubexd/ui generate; \
    elif grep -q '"generate"[[:space:]]*:' /build/package.json; then \
      pnpm generate; \
    else \
      pnpm build; \
    fi; \
    OUTPUT_DIR=""; \
    for candidate in "packages/ui/.output/public" ".output/public" "dist" "build" ".output" "public"; do \
      if [ -f "/build/${candidate}/index.html" ]; then \
        OUTPUT_DIR="${candidate}"; \
        break; \
      fi; \
    done; \
    if [ -z "${OUTPUT_DIR}" ]; then \
      echo "❌ 未找到包含 index.html 的前端构建产物，/build 目录如下："; \
      ls -la /build; \
      exit 1; \
    fi; \
    echo "✅ 前端产物验证通过: /build/${OUTPUT_DIR}"; \
    mkdir -p /build/final; \
    cp -r "/build/${OUTPUT_DIR}/"* /build/final/

# ========== 第二阶段：获取目标架构的 Mihomo 内核 ==========
# 不加 --platform，使其运行在目标架构上，TARGETARCH 才是真实的目标架构
FROM alpine:3.20 AS kernel

ARG TARGETARCH
ARG TARGETVARIANT
ARG MI_VERSION

RUN apk add --no-cache curl ca-certificates gzip

RUN set -eux; \
    case "${TARGETARCH}/${TARGETVARIANT}" in \
      amd64/*)   ASSET="mihomo-linux-amd64-compatible-${MI_VERSION}.gz" ;; \
      arm64/*)   ASSET="mihomo-linux-arm64-${MI_VERSION}.gz" ;; \
      arm/v7)    ASSET="mihomo-linux-armv7-${MI_VERSION}.gz" ;; \
      arm/v6)    ASSET="mihomo-linux-armv6-${MI_VERSION}.gz" ;; \
      ppc64le/*) ASSET="mihomo-linux-ppc64le-${MI_VERSION}.gz" ;; \
      riscv64/*) ASSET="mihomo-linux-riscv64-${MI_VERSION}.gz" ;; \
      s390x/*)   ASSET="mihomo-linux-s390x-${MI_VERSION}.gz" ;; \
      *) echo "unsupported platform: ${TARGETARCH}/${TARGETVARIANT}" >&2; exit 1 ;; \
    esac; \
    curl -fsSL "https://github.com/MetaCubeX/mihomo/releases/download/${MI_VERSION}/${ASSET}" -o /tmp/mihomo.gz; \
    gunzip -c /tmp/mihomo.gz > /usr/local/bin/mihomo; \
    chmod +x /usr/local/bin/mihomo; \
    /usr/local/bin/mihomo -v

# ========== 第三阶段：运行时镜像（Caddy + Mihomo） ==========
FROM caddy:2-alpine

ARG MI_VERSION
ARG METACUBEXD_VERSION

# 运行时环境变量（敏感数据建议运行时通过 -e 或 secrets 注入，此处保持空占位）
ENV MI_VERSION=${MI_VERSION} \
    METACUBEXD_VERSION=${METACUBEXD_VERSION} \
    LOG_LEVEL="info" \
    CLASH_SECRET="" \
    SUBSCRIBE_NAME="default" \
    SUBSCRIBE_URL="" \
    SUBSCRIBE_MODE="auto"

LABEL org.opencontainers.image.title="mihomo" \
      org.opencontainers.image.description="Mihomo（Clash Meta）内核 ${MI_VERSION} + Metacubexd 面板 ${METACUBEXD_VERSION} + Caddy 的多架构一体化代理镜像。 | Multi-arch proxy image bundling Mihomo ${MI_VERSION}, Metacubexd ${METACUBEXD_VERSION} dashboard and Caddy." \
      org.opencontainers.image.version="${MI_VERSION}" \
      org.opencontainers.image.url="https://www.daitcc.top" \
      org.opencontainers.image.source="https://github.com/daitcl/mihomo" \
      org.opencontainers.image.documentation="https://github.com/daitcl/mihomo/blob/main/README.md" \
      org.opencontainers.image.licenses="MIT" \
      org.opencontainers.image.vendor="daitcl" \
      org.opencontainers.image.authors="daitcl" \
      com.daitcl.mihomo.version="${MI_VERSION}" \
      com.daitcl.metacubexd.version="${METACUBEXD_VERSION}" \
      com.daitcl.mihomo.website="https://www.daitcc.top" \
      com.daitcl.mihomo.blog="https://blog.daitcc.top" \
      com.daitcl.mihomo.config-path="/root/.config/mihomo/config.yaml" \
      com.daitcl.mihomo.config-template="/app/config.yaml.template" \
      com.daitcl.mihomo.ports="7890,7891,7892,7893,7894,9090,8080"

# 安装运行时依赖
RUN apk add --no-cache curl bash gettext coreutils tzdata libcap \
    && rm -rf /var/cache/apk/*

# 从 kernel 阶段复制 Mihomo 内核（避免在目标镜像中重复下载）
COPY --from=kernel /usr/local/bin/mihomo /usr/local/bin/mihomo
RUN setcap 'cap_net_bind_service=+ep' /usr/local/bin/mihomo

# 复制前端产物
WORKDIR /srv
COPY --from=frontend-builder /build/final/ ./

# 复制配置文件与入口脚本
COPY Caddyfile .
COPY config.yaml.template /app/config.yaml.template
COPY docker-entrypoint.sh /docker-entrypoint.sh
RUN chmod +x /docker-entrypoint.sh \
    && caddy fmt --overwrite /srv/Caddyfile

# 创建运行时目录。Caddy 保持以 root 运行（与官方镜像默认行为一致），
# 以兼容 docker-compose 中宿主机 bind mount 的属主设置
# （bind mount 会覆盖镜像内属主，root 运行可避免权限问题）
RUN mkdir -p /data /config

EXPOSE 7890 7891 7892 7893 7894 9090 8080

# 健康检查
HEALTHCHECK --interval=30s --timeout=10s --start-period=5s --retries=3 \
    CMD curl -f http://localhost:8080/ || exit 1

ENTRYPOINT ["/docker-entrypoint.sh"]