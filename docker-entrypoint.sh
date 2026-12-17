#!/bin/sh
set -e

# ========== 订阅环境变量解析（单订阅 / 多订阅） ==========
# SUBSCRIBE_MODE=auto（默认）：设置了任一 SUBSCRIBE_URL_N 即用多订阅，否则用单订阅
# SUBSCRIBE_MODE=single      ：强制单订阅，使用 SUBSCRIBE_URL / SUBSCRIBE_NAME
# SUBSCRIBE_MODE=multi       ：强制多订阅，使用 SUBSCRIBE_URL_1..N /
#                              SUBSCRIBE_NAME_1..N / SUBSCRIBE_PREFIX_1..N
MAX_SUBSCRIBE_ENTRIES=20

yaml_escape() {
    printf '%s' "$1" | LC_ALL=C sed 's/\\/\\\\/g; s/"/\\"/g'
}

append_provider() {
    p_name="$1"
    p_url="$2"
    p_path="$3"
    p_prefix="$4"
    esc_name=$(yaml_escape "${p_name}")
    esc_url=$(yaml_escape "${p_url}")
    PROXY_PROVIDERS="${PROXY_PROVIDERS}  \"${esc_name}\":
    type: http
    url: \"${esc_url}\"
    path: ${p_path}
    interval: 86400
    health-check:
      enable: true
      url: \"https://www.gstatic.com/generate_204\"
      interval: 300
"
    if [ -n "${p_prefix}" ]; then
        esc_prefix=$(yaml_escape "${p_prefix}")
        PROXY_PROVIDERS="${PROXY_PROVIDERS}    override:
      additional-prefix: \"${esc_prefix}\"
"
    fi
    used_names="${used_names}${p_name}
"
    if [ -z "${SUBSCRIBE_NAMES}" ]; then
        SUBSCRIBE_NAMES="${p_name}"
    else
        SUBSCRIBE_NAMES="${SUBSCRIBE_NAMES}, ${p_name}"
    fi
    SUBSCRIBE_COUNT=$((SUBSCRIBE_COUNT + 1))
}

unique_provider_name() {
    base="$1"
    candidate="${base}"
    suffix=2
    while printf '%s\n' "${used_names}" | grep -Fxq -e "${candidate}"; do
        candidate="${base}_${suffix}"
        suffix=$((suffix + 1))
    done
    printf '%s' "${candidate}"
}

has_numbered_subscription() {
    i=1
    while [ "${i}" -le "${MAX_SUBSCRIBE_ENTRIES}" ]; do
        url=$(printenv "SUBSCRIBE_URL_${i}" 2>/dev/null || true)
        if [ -n "${url}" ]; then
            return 0
        fi
        i=$((i + 1))
    done
    return 1
}

add_single_subscription() {
    name="${SUBSCRIBE_NAME:-}"
    if [ -z "${name}" ] || [ "${name}" = "default" ]; then
        name="main"
    fi
    name=$(unique_provider_name "${name}")
    append_provider "${name}" "${SUBSCRIBE_URL}" "./providers/main.yaml" ""
}

add_multi_subscriptions() {
    i=1
    while [ "${i}" -le "${MAX_SUBSCRIBE_ENTRIES}" ]; do
        url=$(printenv "SUBSCRIBE_URL_${i}" 2>/dev/null || true)
        if [ -n "${url}" ]; then
            name=$(printenv "SUBSCRIBE_NAME_${i}" 2>/dev/null || true)
            prefix=$(printenv "SUBSCRIBE_PREFIX_${i}" 2>/dev/null || true)
            if [ -z "${name}" ] || [ "${name}" = "default" ]; then
                name="sub${i}"
            fi
            name=$(unique_provider_name "${name}")
            append_provider "${name}" "${url}" "./providers/provider-${i}.yaml" "${prefix}"
        fi
        i=$((i + 1))
    done
}

build_proxy_providers() {
    mode=$(printf '%s' "${SUBSCRIBE_MODE:-auto}" | LC_ALL=C tr '[:upper:]' '[:lower:]')
    PROXY_PROVIDERS=""
    SUBSCRIBE_MODE="未配置"
    SUBSCRIBE_NAMES=""
    SUBSCRIBE_COUNT=0
    used_names=""

    case "${mode}" in
        single)
            if [ -n "${SUBSCRIBE_URL:-}" ]; then
                SUBSCRIBE_MODE="单订阅"
                add_single_subscription
            else
                SUBSCRIBE_MODE="单订阅"
                echo "⚠️  已指定单订阅模式，但未设置 SUBSCRIBE_URL，proxy-providers 将为空"
            fi
            ;;
        multi)
            SUBSCRIBE_MODE="多订阅"
            if has_numbered_subscription; then
                add_multi_subscriptions
            elif [ -n "${SUBSCRIBE_URL:-}" ]; then
                # 只设置了 SUBSCRIBE_URL 时按 1 号订阅处理
                add_single_subscription
            else
                echo "⚠️  已指定多订阅模式，但未设置 SUBSCRIBE_URL_1..N，proxy-providers 将为空"
            fi
            ;;
        auto|*)
            if has_numbered_subscription; then
                SUBSCRIBE_MODE="多订阅"
                add_multi_subscriptions
            elif [ -n "${SUBSCRIBE_URL:-}" ]; then
                SUBSCRIBE_MODE="单订阅"
                add_single_subscription
            else
                echo "⚠️  未设置 SUBSCRIBE_URL 或 SUBSCRIBE_URL_N，proxy-providers 将为空"
            fi
            ;;
    esac
    export PROXY_PROVIDERS
}

build_proxy_providers

echo "=========================================="
echo "启动 Mihomo + Metacubexd 集成容器"
echo "=========================================="
echo "Mihomo 版本:      ${MI_VERSION}"
echo "Metacubexd 版本:  ${METACUBEXD_VERSION}"
echo "日志级别:         ${LOG_LEVEL:-info}"
echo "订阅模式:         ${SUBSCRIBE_MODE}（${SUBSCRIBE_COUNT} 个）"
echo "订阅名称:         ${SUBSCRIBE_NAMES:-未设置}"
echo "=========================================="

# 配置路径
CONFIG_DIR="/root/.config/mihomo"
CONFIG_FILE="${CONFIG_DIR}/config.yaml"
TEMPLATE_FILE="/app/config.yaml.template"

# 1. 生成 Mihomo 配置文件
mkdir -p "${CONFIG_DIR}"
if [ ! -f "${CONFIG_FILE}" ]; then
    echo "生成 Mihomo 配置文件..."
    if [ -f "${TEMPLATE_FILE}" ]; then
        # 用 envsubst 替换普通变量，再用 awk 注入多行 proxy-providers 块
        # （避免 envsubst 在部分平台对非 ASCII 环境变量值做转码）
        envsubst '${LOG_LEVEL} ${CLASH_SECRET}' < "${TEMPLATE_FILE}" | awk -v placeholder='${PROXY_PROVIDERS}' '
            $0 == placeholder || $0 == placeholder "\r" {
                print ENVIRON["PROXY_PROVIDERS"]
                next
            }
            { print }
        ' > "${CONFIG_FILE}"
        echo "✅ 配置文件已生成: ${CONFIG_FILE}"
    else
        echo "❌ 错误: 未找到配置模板"
        exit 1
    fi
else
    echo "📁 使用现有配置文件: ${CONFIG_FILE}"
fi

# 2. 验证配置
echo "验证 Mihomo 配置..."
if mihomo -d "${CONFIG_DIR}" -t 2>/dev/null; then
    echo "✅ Mihomo 配置文件验证通过"
else
    echo "⚠️  Mihomo 配置文件验证失败，但继续启动..."
fi

# 3. 启动 Caddy Web 服务器
echo "启动 Caddy Web 服务器..."
caddy run --config /srv/Caddyfile --adapter caddyfile &

# 等待 Caddy 启动
sleep 2

# 4. 在前台启动 Mihomo
echo "启动 Mihomo 核心..."
exec mihomo -d "${CONFIG_DIR}"
