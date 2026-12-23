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

CORE_DIR="files/etc/openclash/core"
CORE_FILE="$CORE_DIR/clash_meta"

# 官方内核仓库：core 分支下 master/<meta|smart>/clash-linux-<arch>.tar.gz
CORE_URL="https://raw.githubusercontent.com/vernesong/OpenClash/core/master/${CORE_TYPE}/clash-linux-${ARCH}.tar.gz"

echo ">>> OpenClash core: type=${CORE_TYPE}, arch=${ARCH}"
echo ">>> URL: ${CORE_URL}"

mkdir -p "$CORE_DIR"

# tar.gz 包内是名为 clash 的可执行文件，解压到 stdout 后写入 clash_meta
wget -qO- "$CORE_URL" | tar xOzf - > "$CORE_FILE"

[ -s "$CORE_FILE" ] || { echo "ERROR: downloaded core is empty" >&2; exit 1; }

chmod 4755 "$CORE_FILE"
echo ">>> Installed ${CORE_FILE} ($(du -h "$CORE_FILE" | awk '{print $1}'))"
