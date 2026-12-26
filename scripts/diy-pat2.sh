#!/bin/bash

# 防止第三方源带入大写版 luci-app-adguardhome，与官方 adguardhome 包冲突
rm -rf feeds/luci/applications/luci-app-adguardhome
rm -f package/feeds/luci/luci-app-adguardhome package/luci-app-adguardhome
[ -f feeds/packages/net/adguardhome/Makefile ] || { echo "ERROR: official adguardhome feed not found"; exit 1; }
rm -rf feeds/packages/net/lucky
rm -rf feeds/luci/applications/luci-app-lucky
rm -f package/feeds/packages/lucky
rm -f package/feeds/luci/luci-app-lucky

# 自检：确认最终生效的是 3.5.0
echo "=== lucky version check ==="
grep -H '^PKG_VERSION' package/lucky/lucky/Makefile package/lucky/luci-app-lucky/Makefile

OC_KEEP="$(find package/luci-app-openclash -type f -path '*uci-defaults/luci-openclash' 2>/dev/null | head -n1)"
if [ -n "$OC_KEEP" ]; then
    sed -i -E 's|^[[:space:]]*/etc/openclash/[[:space:]]*$|/etc/openclash/config/\n/etc/openclash/custom/|' "$OC_KEEP"
    echo "patched OpenClash keep.d source: $OC_KEEP"
    grep -n -A3 'keep.d/luci-app-openclash' "$OC_KEEP" || echo "WARN: keep.d patch target not found"
else
    echo "WARN: OpenClash uci-defaults not found; backup will stay oversized"
fi

# 剔除上游默认启用的无关应用（luci.mk 的 DEFAULT_* 默认 y，仅写 .config 的 =n 会被拉回）
# - luci-theme-design：附带「系统 → design主题设置」，并提供虚拟包 luci-app-design-config
# - luci-app-ssr-plus：附带「服务 → shadowsocksr plus+」，同时带入中文语言包与 xray/mihomo 等依赖
rm -rf feeds/luci/themes/luci-theme-design
rm -f package/feeds/luci/luci-theme-design
rm -rf feeds/helloworld/luci-app-ssr-plus
rm -f package/feeds/helloworld/luci-app-ssr-plus
