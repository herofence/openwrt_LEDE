#!/bin/bash
# 预置 OpenClash 内核到固件
set -eo pipefail

ARCH="${1:-amd64}"
CORE_TYPE="${CLASH_CORE_TYPE:-meta}"

case "$CORE_TYPE" in
    meta|smart) ;;
    *)
        echo "ERROR: CLASH_CORE_TYPE must be 'meta' or 'smart', got: $CORE_TYPE" >&2
        exit 1
        ;;
esac

# OpenClash 配置里的 core_version 决定微架构：
#   linux-amd64-v1 → x86-64 baseline（SSE2），老机器兼容性最好
#   linux-amd64    → v3（AVX2），仅较新 CPU 可运行
case "$ARCH" in
    amd64) DEFAULT_CORE_VERSION="linux-amd64-v1" ;;
    *)     DEFAULT_CORE_VERSION="linux-${ARCH}" ;;
esac
CORE_VERSION="${CLASH_CORE_VERSION:-$DEFAULT_CORE_VERSION}"

CORE_DIR="files/etc/openclash/core"
CORE_FILE="$CORE_DIR/clash_meta"

# 官方内核仓库：core 分支下 master/<meta|smart>/clash-<core_version>.tar.gz
CORE_FILE_NAME="clash-${CORE_VERSION}.tar.gz"
CORE_URL="https://raw.githubusercontent.com/vernesong/OpenClash/core/master/${CORE_TYPE}/${CORE_FILE_NAME}"

echo ">>> OpenClash core: type=${CORE_TYPE}, version=${CORE_VERSION}, arch=${ARCH}"
echo ">>> URL: ${CORE_URL}"

mkdir -p "$CORE_DIR"

# tar.gz 包内是名为 clash 的可执行文件，解压到 stdout 后写入 clash_meta
wget -qO- "$CORE_URL" | tar xOzf - > "$CORE_FILE"

[ -s "$CORE_FILE" ] || { echo "ERROR: downloaded core is empty" >&2; exit 1; }

chmod 4755 "$CORE_FILE"

# 在 amd64 构建机上直接执行 -v，确保内核能在基础 x86-64 CPU 上运行且版本标识正确
if [ "$ARCH" = "amd64" ]; then
    CORE_VER="$("$CORE_FILE" -v 2>&1 | head -1)" || { echo "ERROR: preset core failed to run: ${CORE_VER}" >&2; exit 1; }
    echo ">>> Core -v: ${CORE_VER}"
    if [ "$CORE_TYPE" = "smart" ]; then
        printf '%s' "$CORE_VER" | grep -qi 'smart' || { echo "ERROR: preset core is not a Smart build" >&2; exit 1; }
    fi
fi

echo ">>> Installed ${CORE_FILE} ($(du -h "$CORE_FILE" | awk '{print $1}'))"
