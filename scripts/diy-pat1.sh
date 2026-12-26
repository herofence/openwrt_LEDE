#!/bin/bash

# 将默认IP 192.168.1.1替换为192.168.2.1
sed -i 's/192.168.1.1/192.168.2.1/g' package/base-files/files/bin/config_generate
# boot分区对齐
sed -i 's/256/1024/g' target/linux/x86/image/Makefile

# 更改默认 Shell 为 zsh
sed -i 's/\/bin\/ash/\/usr\/bin\/zsh/g' package/base-files/files/etc/passwd

# 修改默认时区
GEN_CFG="package/base-files/files/bin/config_generate"
sed -i "s/set system\.@system\[-1\]\.timezone='.*'/set system.@system[-1].timezone='CST-8'/" "$GEN_CFG"
sed -i "s/set system\.@system\[-1\]\.zonename='.*'/set system.@system[-1].zonename='Asia\/Shanghai'/" "$GEN_CFG"
grep -q "timezone='CST-8'" "$GEN_CFG" && grep -q "zonename='Asia/Shanghai'" "$GEN_CFG" || { echo "ERROR: 默认时区修改失败"; exit 1; }

# 移除要替换的包
rm -rf feeds/packages/net/mosdns
rm -rf feeds/packages/net/smartdns
rm -rf feeds/luci/themes/luci-theme-argon
rm -rf feeds/luci/applications/luci-app-mosdns
rm -rf feeds/luci/applications/luci-app-netdata
# 官方 AdGuardHome 来自 feeds/packages/net/adguardhome（核心与 Web 界面均内置）
[ -f feeds/packages/net/adguardhome/Makefile ] || { echo "ERROR: feeds/packages/net/adguardhome not found"; exit 1; }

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
#EasyTier
git clone --depth=1 https://github.com/EasyTier/luci-app-easytier package/luci-app-easytier
#其它
git clone --depth=1 -b openwrt-18.06 https://github.com/tty228/luci-app-wechatpush package/luci-app-serverchan
git clone --depth=1 https://github.com/ilxp/luci-app-ikoolproxy package/luci-app-ikoolproxy
git clone --depth=1 https://github.com/esirplayground/luci-app-poweroff package/luci-app-poweroff
git clone --depth=1 https://github.com/Jason6111/luci-app-netdata package/luci-app-netdata
git_sparse_clone main https://github.com/Lienol/openwrt-package luci-app-filebrowser luci-app-ssr-mudb-server
git_sparse_clone openwrt-18.06 https://github.com/immortalwrt/luci applications/luci-app-eqos
# 科学上网插件
git clone --depth=1 https://github.com/vernesong/OpenClash.git package/luci-app-openclash

# 修复 iStore 前端界面显示英文的问题：
ISTORE_I18N_MK="package/istore/luci/luci-app-store/src/Makefile"
[ -f "$ISTORE_I18N_MK" ] || { echo "ERROR: $ISTORE_I18N_MK not found"; exit 1; }
sed -i 's|$(wildcard ${CURDIR}/po/$(lang)/\*.po)|$(wildcard ${CURDIR}/po/$(call LuciPoDir,$(lang))/*.po)|' "$ISTORE_I18N_MK"
sed -i 's|$(basename $(notdir $(po))).$(lang).lmo|$(basename $(notdir $(po))).$(firstword $(LUCI_LC_ALIAS.$(lang)) $(lang)).lmo|' "$ISTORE_I18N_MK"
grep -q 'LuciPoDir,$(lang)' "$ISTORE_I18N_MK" || { echo "ERROR: iStore i18n patch failed"; exit 1; }

# 修改本地时间格式
sed -i 's#os.date()#os.date("%Y-%m-%d %H:%M:%S") .. " " .. translate(os.date("%A"))#g' package/lean/autocore/files/*/index.htm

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
