#!/bin/bash

rm -rf feeds/luci/applications/luci-app-adguardhome
rm -f package/feeds/luci/luci-app-adguardhome
[ -f package/luci-app-adguardhome/Makefile ] || { echo "ERROR: luci-app-adguardhome not found"; exit 1; }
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
