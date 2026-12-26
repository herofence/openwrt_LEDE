#!/bin/sh
# -----------------------------------------------------------------------------
# 作者个人设备的 AdGuardHome DNS 分流恢复脚本（不参与固件编译，不进入固件镜像）
#
# 用途：刷入 openwrt_LEDE 通用固件后，在路由器本机执行本脚本，恢复作者设备的
#       AdGuardHome DNS 链路（53 -> 5353 重定向、LuCI 服务菜单跳转、升级保留项）。
#       其他使用者无需执行：固件默认开箱即用（官方 adguardhome 包，DNS 53 / Web 3000）。
#
# 用法：
#   sh /tmp/restore-adguardhome.sh
#   AGH_USER=herofence AGH_PASS='你的密码' sh /tmp/restore-adguardhome.sh
#       （可选：同时强制刷新订阅规则；不传则不自动刷新，避免明文密码留存）
#
# 可选环境变量：
#   ZT_IFACE       指定 ZeroTier 接口名（默认自动探测 zt* 接口）
#   AGH_WEB_PORT   AdGuardHome Web 端口（默认从 YAML 读取，读不到则 3001）
#   AGH_USER / AGH_PASS  仅用于强制刷新订阅，不写死在脚本中
#
# 说明：本脚本不会修改 /etc/adguardhome/adguardhome.yaml（自定义规则、订阅、
#       fallback_dns、Web 账号请通过 sysupgrade 备份恢复）。
# -----------------------------------------------------------------------------
set -eu

[ -f /etc/openwrt_release ] || { echo "ERROR: 请在 OpenWrt 设备本机执行本脚本" >&2; exit 1; }

NFT_FILE=/etc/nftables.d/90-adguardhome-dns.nft
MENU_FILE=/usr/share/luci/menu.d/zz-adguardhome.json
KEEP_FILE=/etc/sysupgrade.conf
AGH_CFG=/etc/adguardhome/adguardhome.yaml

# 自动探测 ZeroTier 接口名（例如 ztjlhr3s3q），可通过 ZT_IFACE 覆盖
ZT_IFACE="${ZT_IFACE:-}"
if [ -z "$ZT_IFACE" ]; then
    ZT_IFACE=$(ip -o link show 2>/dev/null | awk -F': ' '$2 ~ /^zt[a-z0-9_-]+$/ {print $2; exit}' || true)
fi
if [ -n "$ZT_IFACE" ]; then
    echo "检测到 ZeroTier 接口: $ZT_IFACE"
else
    echo "未检测到 ZeroTier 接口，仅使用通用接口"
fi

# 仅包含实际存在的接口；排除 pppoe-wan（避免开放 DNS 代理）与 lo（避免 AGH <-> dnsmasq 循环）
IFACES='"br-lan", "docker0", "utun"'
if [ -n "$ZT_IFACE" ]; then
    IFACES="\"br-lan\", \"$ZT_IFACE\", \"docker0\", \"utun\""
fi

mkdir -p /etc/nftables.d
cat > "$NFT_FILE" <<EOF
# 将内网各接口的 53 端口 DNS 查询统一重定向到 AdGuardHome（:5353）
# 仅匹配内网接口：排除 pppoe-wan（避免开放 DNS 代理）、排除 lo（避免 AGH <-> dnsmasq 循环）
# 由 restore-adguardhome.sh 生成，请勿固化进公开固件 files/
chain agh_dns_front {
    type nat hook prerouting priority -151; policy accept;
    iifname { $IFACES } meta l4proto { tcp, udp } th dport 53 counter redirect to :5353 comment "AdGuard Home DNS front"
}
EOF
echo "已写入 $NFT_FILE"

# Web 端口：优先读取 AGH YAML 的 web.port，其次环境变量，最后默认 3001
AGH_WEB_PORT="${AGH_WEB_PORT:-}"
if [ -z "$AGH_WEB_PORT" ] && [ -f "$AGH_CFG" ]; then
    AGH_WEB_PORT=$(awk '/^web:/{f=1;next} f&&/^[^[:space:]]/{f=0} f&&/^[[:space:]]*port:/{print $2;exit}' "$AGH_CFG" || true)
fi
AGH_WEB_PORT="${AGH_WEB_PORT:-3001}"

# LuCI 服务菜单跳转：动态取 LAN IP，避免写死网段
LAN_IP=$(uci -q get network.lan.ipaddr 2>/dev/null || true)
LAN_IP="${LAN_IP:-192.168.2.1}"
mkdir -p /usr/share/luci/menu.d
cat > "$MENU_FILE" <<EOF
{
	"admin/services/adguardhome": {
		"title": "AdGuardHome",
		"order": 95,
		"action": {
			"type": "call",
			"module": "luci.http",
			"function": "redirect",
			"parameters": [ "http://${LAN_IP}:${AGH_WEB_PORT}/" ]
		}
	}
}
EOF
echo "已写入 $MENU_FILE (http://${LAN_IP}:${AGH_WEB_PORT}/)"

# 追加 sysupgrade 保留项（幂等）
add_keep() {
    grep -qxF "$1" "$KEEP_FILE" || printf '%s\n' "$1" >> "$KEEP_FILE"
}
add_keep /etc/adguardhome/adguardhome.yaml
add_keep /etc/nftables.d/90-adguardhome-dns.nft
add_keep /usr/share/luci/menu.d/zz-adguardhome.json
echo "已确认 sysupgrade.conf 保留项"

# 重载防火墙使 nft 规则生效
if /etc/init.d/firewall reload >/dev/null 2>&1; then
    echo "防火墙已重载"
else
    echo "WARN: 防火墙重载失败，请手动执行 /etc/init.d/firewall restart" >&2
fi

# 校验 AGH 配置与 5353 监听
if [ -f "$AGH_CFG" ]; then
    if grep -Eq '^[[:space:]]*port:[[:space:]]*5353' "$AGH_CFG"; then
        echo "AGH 配置正常（DNS 5353）"
    else
        echo "WARN: $AGH_CFG 中未见 DNS port: 5353，请确认已恢复含 5353 的 AGH 备份配置" >&2
    fi
else
    echo "WARN: 未找到 $AGH_CFG，请先恢复 AdGuardHome 的 YAML 配置备份" >&2
fi
if command -v ss >/dev/null 2>&1; then
    if ss -lntp 2>/dev/null | grep -q ':5353'; then
        echo "5353 端口监听中"
    else
        echo "WARN: 5353 未监听，请检查 adguardhome 服务状态" >&2
    fi
fi

# 可选：强制刷新订阅（仅在显式提供账号密码时执行，避免明文凭据入库）
if [ -n "${AGH_USER:-}" ] && [ -n "${AGH_PASS:-}" ]; then
    if curl -fsS -u "${AGH_USER}:${AGH_PASS}" -X POST \
        -H 'Content-Type: application/json' \
        -d '{"force":true}' \
        "http://127.0.0.1:${AGH_WEB_PORT}/control/filtering/refresh" >/dev/null; then
        echo "已强制刷新 AdGuardHome 订阅规则"
    else
        echo "WARN: 订阅刷新失败，请检查 AGH 账号与 Web 端口" >&2
    fi
fi

echo "完成。可用 nft list chain inet fw4 agh_dns_front 检查规则。"
