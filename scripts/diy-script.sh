#!/bin/bash

# 将默认IP 192.168.1.1替换为192.168.2.1
sed -i 's/192.168.1.1/192.168.2.1/g' package/base-files/files/bin/config_generate
# boot分区对齐
sed -i 's/256/1024/g' target/linux/x86/image/Makefile

# 更改默认 Shell 为 zsh
sed -i 's/\/bin\/ash/\/usr\/bin\/zsh/g' package/base-files/files/etc/passwd

# 修改默认时区（/etc/config/system 是 UCI 配置文件，不能用 uci set 语法）
SYS_CFG="package/base-files/files/etc/config/system"
sed -i "s/option timezone '.*'/option timezone 'CST-8'/" "$SYS_CFG"
if grep -q "option zonename" "$SYS_CFG"; then
    sed -i "s|option zonename '.*'|option zonename 'Asia/Shanghai'|" "$SYS_CFG"
else
    sed -i "/option timezone 'CST-8'/a\	option zonename 'Asia/Shanghai'" "$SYS_CFG"
fi

# 拉取仓库文件夹
function merge_package() {
	# 参数1是分支名,参数2是库地址,参数3是所有文件下载到指定路径。
	# 同一个仓库下载多个文件夹直接在后面跟文件名或路径，空格分开。
	# 示例:
	# merge_package master https://github.com/WYC-2020/openwrt-packages package/openwrt-packages luci-app-eqos luci-app-openclash luci-app-ddnsto ddnsto 
	if [[ $# -lt 3 ]]; then
		echo "Syntax error: [$#] [$*]" >&2
		return 1
	fi
	trap 'rm -rf "$tmpdir"' EXIT
	branch="$1" curl="$2" target_dir="$3" && shift 3
	rootdir="$PWD"
	localdir="$target_dir"
	[ -d "$localdir" ] || mkdir -p "$localdir"
	tmpdir="$(mktemp -d)" || exit 1
	git clone -b "$branch" --depth 1 --filter=blob:none --sparse "$curl" "$tmpdir"
	cd "$tmpdir"
	git sparse-checkout init --cone
	git sparse-checkout set "$@"
	# 使用循环逐个移动文件夹
	for folder in "$@"; do
		mv -f "$folder" "$rootdir/$localdir"
	done
	cd "$rootdir"
}

# 移除要替换的包
rm -rf feeds/packages/net/mosdns
rm -rf feeds/packages/net/smartdns
rm -rf feeds/luci/themes/luci-theme-argon
rm -rf feeds/luci/applications/luci-app-mosdns
rm -rf feeds/luci/applications/luci-app-netdata
rm -rf feeds/luci/applications/luci-app-pushbot

# Git稀疏克隆，只克隆指定目录到本地
function git_sparse_clone() {
  branch="$1" repourl="$2" && shift 2
  git clone --depth=1 -b $branch --single-branch --filter=blob:none --sparse $repourl
  repodir=$(echo $repourl | awk -F '/' '{print $(NF)}')
  cd $repodir && git sparse-checkout set $@
  mv -f $@ ../package
  cd .. && rm -rf $repodir
}

# 添加额外插件
#mosdns
git clone --depth=1 https://github.com/sbwml/luci-app-mosdns package/luci-app-mosdns
# 主题
git clone https://github.com/herofence/luci-theme-argon package/luci-theme-argon
git clone --depth=1 https://github.com/herofence/luci-app-argon-config package/luci-app-argon-config
git clone https://github.com/y9858/luci-theme-opentomcat package/luci-theme-opentomcat
# smartdns
git clone --depth=1 -b lede https://github.com/pymumu/luci-app-smartdns package/luci-app-smartdns
git clone --depth=1 https://github.com/pymumu/openwrt-smartdns package/smartdns
# diskman
git clone https://github.com/lisaac/luci-app-diskman package/applications/luci-app-diskman
# lucky
git clone https://github.com/gdy666/luci-app-lucky.git package/lucky
# istore
git clone --depth=1 https://github.com/linkease/istore package/istore
git clone --depth=1 https://github.com/linkease/nas-packages package/nas-packages
git clone --depth=1 https://github.com/linkease/nas-packages-luci package/nas-packages-luci
# 内网测速
git clone https://github.com/sirpdboy/netspeedtest.git package/netspeedtest
# adguardhome
git clone https://github.com/kenzok78/luci-app-adguardhome.git package/luci-app-adguardhome
#EasyTier
git clone --depth=1 https://github.com/EasyTier/luci-app-easytier package/luci-app-easytier
#tailscale
# git clone https://github.com/asvow/luci-app-tailscale package/luci-app-tailscale
#其它
git clone --depth=1 -b openwrt-18.06 https://github.com/tty228/luci-app-wechatpush package/luci-app-serverchan
git clone --depth=1 https://github.com/ilxp/luci-app-ikoolproxy package/luci-app-ikoolproxy
git clone --depth=1 https://github.com/esirplayground/luci-app-poweroff package/luci-app-poweroff
git clone --depth=1 https://github.com/Jason6111/luci-app-netdata package/luci-app-netdata
git_sparse_clone main https://github.com/Lienol/openwrt-package luci-app-filebrowser luci-app-ssr-mudb-server
git_sparse_clone openwrt-18.06 https://github.com/immortalwrt/luci applications/luci-app-eqos
# 科学上网插件
git clone --depth=1 https://github.com/vernesong/OpenClash.git package/luci-app-openclash
# git clone https://github.com/xiaorouji/openwrt-passwall-packages package/openwrt-passwall
# git clone https://github.com/xiaorouji/openwrt-passwall package/luci-app-passwall

# 更改默认主题
sed -i "s/luci-theme-bootstrap/luci-theme-argon/g" ./feeds/luci/collections/luci/Makefile

# x86 型号只显示 CPU 型号
sed -i 's/${g}.*/${a}${b}${c}${d}${e}${f}${hydrid}/g' package/lean/autocore/files/x86/autocore

# 修改本地时间格式
sed -i 's#os.date()#os.date("%Y-%m-%d %H:%M:%S") .. " " .. translate(os.date("%A"))#g' package/lean/autocore/files/*/index.htm
sed -i 's/os.date("%c")/os.date("%Y-%m-%d %H:%M:%S")/g' feeds/luci/modules/luci-mod-admin-mini/luasrc/controller/mini/system.lua

# 最大连接数修改为65535
sed -i '/customized in this file/a net.netfilter.nf_conntrack_max=65535' package/base-files/files/etc/sysctl.conf
# 修改版本为编译日期
date_version=$(date +"%y.%m.%d")
orig_version=$(cat "package/lean/default-settings/files/zzz-default-settings" | grep DISTRIB_REVISION= | awk -F "'" '{print $2}')
sed -i "s/${orig_version}/R${date_version} by herofence/g" package/lean/default-settings/files/zzz-default-settings

# 修复 hostapd 报错
cp -f $GITHUB_WORKSPACE/scripts/011-fix-mbo-modules-build.patch package/network/services/hostapd/patches/011-fix-mbo-modules-build.patch

# 修正部分从第三方仓库拉取的软件 Makefile 路径问题
find package/*/ -maxdepth 2 -path "*/Makefile" | xargs -i sed -i 's/..\/..\/luci.mk/$(TOPDIR)\/feeds\/luci\/luci.mk/g' {}
find package/*/ -maxdepth 2 -path "*/Makefile" | xargs -i sed -i 's/..\/..\/lang\/golang\/golang-package.mk/$(TOPDIR)\/feeds\/packages\/lang\/golang\/golang-package.mk/g' {}
find package/*/ -maxdepth 2 -path "*/Makefile" | xargs -i sed -i 's/PKG_SOURCE_URL:=@GHREPO/PKG_SOURCE_URL:=https:\/\/github.com/g' {}
find package/*/ -maxdepth 2 -path "*/Makefile" | xargs -i sed -i 's/PKG_SOURCE_URL:=@GHCODELOAD/PKG_SOURCE_URL:=https:\/\/codeload.github.com/g' {}

# 取消主题默认设置
find package/luci-theme-*/* -type f -name '*luci-theme-*' -print -exec sed -i '/set luci.main.mediaurlbase/d' {} \;

./scripts/feeds update -a
./scripts/feeds install -a

# ---------- AdGuardHome：清理 feeds 自带同名包，确保最终只使用 kenzok78 版本 ----------
# 必须放在 feeds install -a 之后，否则软链会被重新创建
rm -rf feeds/luci/applications/luci-app-adguardhome
rm -f package/feeds/luci/luci-app-adguardhome
[ -f package/luci-app-adguardhome/Makefile ] || { echo "ERROR: luci-app-adguardhome not found"; exit 1; }

# ---------- lucky 3.5.0：移除 LEDE feeds 自带的旧版 lucky(2.17.8)/luci-app-lucky(1.2.0)，
# 只保留从 gdy666/luci-app-lucky clone 到 package/lucky 的新版核心(3.5.0)与界面(3.0.0-31)。
# 必须放在本脚本的 feeds update/install 之后，否则旧包会被重新装回来。 ----------
rm -rf feeds/packages/net/lucky
rm -rf feeds/luci/applications/luci-app-lucky
rm -f package/feeds/packages/lucky
rm -f package/feeds/luci/luci-app-lucky

# 自检：确认最终生效的是 3.5.0
echo "=== lucky version check ==="
grep -H '^PKG_VERSION' package/lucky/lucky/Makefile package/lucky/luci-app-lucky/Makefile

# ---------------------------------------------------------------------------
# fix sysupgrade keep-config: OpenClash uci-defaults writes keep.d as
# "/etc/openclash/" (whole dir), so core/GeoIP/history get packed into the
# backup (~42MB) which exceeds x86 boot partition free space (~7MB).
# platform_copy_config then fails to write /boot/sysupgrade.tgz and config
# is lost on reboot. Slim the keep.d content to only the dirs that must
# survive an upgrade. NOTE: leave the ALIGN sed (s/256/1024) untouched.
# ---------------------------------------------------------------------------
OC_KEEP="$(find package/luci-app-openclash -type f -path '*uci-defaults/luci-openclash' 2>/dev/null | head -n1)"
if [ -n "$OC_KEEP" ]; then
    sed -i -E 's|^[[:space:]]*/etc/openclash/[[:space:]]*$|/etc/openclash/config/\n/etc/openclash/custom/|' "$OC_KEEP"
    echo "patched OpenClash keep.d source: $OC_KEEP"
    grep -n -A3 'keep.d/luci-app-openclash' "$OC_KEEP" || echo "WARN: keep.d patch target not found"
else
    echo "WARN: OpenClash uci-defaults not found; backup will stay oversized"
fi
