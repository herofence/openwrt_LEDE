#!/bin/bash
# 预置 AdGuardHome 核心二进制到固件（可选脚本）
#
# 当前默认方案通过 configs/x86_64.config 中的
# CONFIG_PACKAGE_luci-app-adguardhome_INCLUDE_binary=y 随固件编译核心，
# 工作流不再调用本脚本。若改为运行时下载核心，可启用本脚本：
#   $GITHUB_WORKSPACE/scripts/preset-adguard-core.sh amd64
# 注意：kenzok78/luci-app-adguardhome 的默认 binpath 为 /usr/bin/AdGuardHome
#（文件，不是目录），旧版路径 /usr/bin/AdGuardHome/AdGuardHome 已不适用。

set -eo pipefail

ARCH="${1:-amd64}"
BIN="files/usr/bin/AdGuardHome"

AGH_CORE="$(curl -fsSL https://api.github.com/repos/AdguardTeam/AdGuardHome/releases/latest \
    | grep "/AdGuardHome_linux_${ARCH}" | awk -F '"' '{print $4}' | head -n1)"
[ -n "$AGH_CORE" ] || { echo "ERROR: AdGuardHome release asset not found for ${ARCH}" >&2; exit 1; }

mkdir -p "$(dirname "$BIN")"
wget -qO- "$AGH_CORE" | tar xOvz > "$BIN"
[ -s "$BIN" ] || { echo "ERROR: downloaded AdGuardHome core is empty" >&2; exit 1; }
chmod 0755 "$BIN"
echo ">>> Installed ${BIN} ($(du -h "$BIN" | awk '{print $1}'))"
