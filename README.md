# openwrt_LEDE

[![Build Status](https://img.shields.io/github/actions/workflow/status/herofence/openwrt_LEDE/X86_64-OpenWrt.yml?branch=main&label=build)](https://github.com/herofence/openwrt_LEDE/actions/workflows/X86_64-OpenWrt.yml)
[![Latest Release](https://img.shields.io/github/v/release/herofence/openwrt_LEDE?label=release)](https://github.com/herofence/openwrt_LEDE/releases/latest)
[![Stars](https://img.shields.io/github/stars/herofence/openwrt_LEDE)](https://github.com/herofence/openwrt_LEDE/stargazers)

基于 [coolsnowwolf/lede](https://github.com/coolsnowwolf/lede) 定制的 **x86_64 通用软路由固件**，通过 GitHub Actions 自动编译并发布。固件预置 OpenClash、AdGuardHome、iStore/易有云、Lucky、Docker、ZeroTier、EasyTier、USB 打印服务器等常用组件，默认简体中文界面与 Argon 主题，开箱即用。

## 目录

- [固件特点](#固件特点)
- [构建版本](#构建版本)
- [默认设置](#默认设置)
- [构建流程](#构建流程)
- [自定义修改](#自定义修改)
- [致谢](#致谢)

---

## 固件特点

### 默认内置功能

以下组件由 [`configs/x86_64.config`](configs/x86_64.config) 显式启用：

| 分类 | 组件 | 说明 |
| --- | --- | --- |
| 网络代理 | OpenClash | 预置 amd64 Smart 内核（`linux-amd64-v1` 通用兼容版），无需进系统再下载 |
| 去广告 | AdGuardHome（官方 `adguardhome` 包） | 内置核心与自带 Web 管理界面，配置随备份保留；不固化个人 DNS 拓扑 |
| DNS 与 IPv6 | dnsmasq-full、ipv6helper、6in4、ip6tables（含 nat/extra）、luci-proto-ipv6 | 完整 IPv6 支持 |
| 异地组网 | ZeroTier、EasyTier | 内置 LuCI 管理界面 |
| 内网穿透 | Cloudflare Tunnel（cloudflared 2026.12.2） | 固化连接器与自启服务及 sysupgrade 保留清单；**不含隧道令牌**，刷机后写入 `/etc/cloudflared/token` 并重启服务即可 |
| 存储与应用 | iStore / 易有云（quickstart + 简体中文）、Lucky、Docker（dockerman）、磁盘管理（diskman） | 含 fdisk、lsblk、blkid、resize2fs、f2fs-tools 等工具 |
| 网络工具 | UPnP、ARP 绑定、WOL、防火墙、uhttpd、拨号（PPP） | 常用路由功能 |
| USB 打印 | luci-app-usb-printer、autosamba、kmod-usb-printer、kmod-lp | 附带 HP LaserJet 1020 固件，插入 USB 自动灌入 |
| 主题 | Argon + argon-config、opentomcat | 自定义 Argon 背景图 |
| 终端 | zsh + oh-my-zsh | 含自动补全、语法高亮、建议插件 |

### 额外引入的可选插件

[`scripts/diy-pat1.sh`](scripts/diy-pat1.sh) 还会把以下第三方源码拉取到 `package/`，默认未勾选，可在 `.config` 中按需启用后重新构建：mosdns、smartdns、netdata、netspeedtest、微信推送（serverchan）、ikoolproxy、poweroff、filebrowser、eqos、ssr-mudb-server。

---

## 构建版本

| 项目 | 说明 |
| --- | --- |
| 上游源码 | `https://github.com/coolsnowwolf/lede`，分支 `master`（每次构建拉取最新提交） |
| 目标平台 | `x86 / x86_64 / generic`（支持 BIOS 与 UEFI 引导） |
| 内核版本 | 随上游源码变化，具体版本见每次 Release 说明中的 `内核版本` 字段 |
| 系统版本标识 | `R<yy.mm.dd> by herofence`（编译日自动写入 `zzz-default-settings`） |
| Release 标签 | `openwrt_X86_64_YYYY.MM.DD_build<Actions 运行序号>`，例如 `openwrt_X86_64_2026.12.22_build348` |
| 构建周期 | 每周五 05:00（北京时间）自动构建一次，也支持手动触发 |
| 运行环境 | `ubuntu-24.04` |

**输出镜像格式**：GRUB / GRUB EFI 引导镜像、squashfs 与 ext4 根文件系统、`.img.gz` 压缩镜像、`rootfs.tar.gz`；内核分区 128 MB、rootfs 分区 2048 MB。每份 Release 附带 `sha256sums` 校验文件和 `build.config`（本次构建的完整 `.config`），同时包含上游最后一次提交的日期、摘要与哈希，便于追溯固件对应的源码版本。

**获取方式**：前往 [Releases](https://github.com/herofence/openwrt_LEDE/releases) 下载最新固件；如需自定义组件，可 Fork 本仓库后自行触发工作流。

---

## 默认设置

| 项目 | 默认值 | 配置位置 |
| --- | --- | --- |
| 管理地址 | `192.168.2.1` | `scripts/diy-pat1.sh` |
| 默认密码 | `password` | 上游默认设置 |
| 默认时区 | `CST-8` / `Asia/Shanghai` | `scripts/diy-pat1.sh`（`config_generate`） |
| 默认 Shell | `/usr/bin/zsh` | `scripts/diy-pat1.sh` |
| 默认主题 | Argon（`/luci-static/argon`），背景图来自仓库根目录 [`background.jpg`](background.jpg) | `scripts/init-settings.sh`、`scripts/theme-setting.sh` |
| 界面语言 | 简体中文（含 iStore 中文语言包修复） | `configs/x86_64.config`、`scripts/diy-pat1.sh` |
| 连接数上限 | `net.netfilter.nf_conntrack_max=65535` | `scripts/diy-pat1.sh` |
| 升级保留配置 | 仅保留 `/etc/config/`、OpenClash 订阅与自定义规则、Lucky/EasyTier 配置、SSH 密钥与用户、hosts/rc.local/crontab/sysctl；AdGuardHome 配置由官方包 `keep.d` 保留 | [`files/etc/sysupgrade.conf`](files/etc/sysupgrade.conf) |

补充说明：

- **首次安装自动应用 Argon 主题**；若升级时勾选"保留配置"，不会覆盖用户已选主题。
- `sysupgrade.conf` 刻意保持精简（仅列出 AdGuardHome 所需的设备专属文件，其余由系统 `keep.d` 与「保留配置」机制处理）；内核分区已扩至 128 MB，`platform_copy_config()` 会把升级备份复制到 `/boot`，空间余量充足。OpenClash 内核由 `scripts/preset-clash-core.sh` 预置进固件，不占备份体积。
- OpenClash 内核默认预置 `amd64` 架构的 Smart 核心，并选用 `linux-amd64-v1`（x86-64 基础指令集）以兼容较老的 CPU；`CLASH_CORE_TYPE` 可在 `smart` / `meta` 间切换，`CLASH_CORE_VERSION` 可按 CPU 能力改为 `linux-amd64`（v3/AVX2）、`linux-amd64-v2` 等；AdGuardHome 采用官方 `adguardhome` 包（含核心与 Web 界面），均无需联网二次下载。
- **AdGuardHome 保持通用**：固件只预置官方包（首次启动默认 DNS `53`、Web `3000`），不写入任何家庭网络拓扑。作者设备使用的 53→5353 内网 DNS 重定向、ZeroTier 接口匹配与 LuCI 服务菜单跳转，改由 [`scripts/restore-adguardhome.sh`](scripts/restore-adguardhome.sh) 在刷机后按需一键恢复，不影响其他使用者开箱即用。
- HP LaserJet 1020 打印机接入后，由 [`10-usb_printer_1020`](files/etc/hotplug.d/usb/10-usb_printer_1020) 热插拔脚本自动把 [`sihp1020.dl`](files/etc/sihp1020.dl) 写入 `/dev/usb/lp0`（日志见 `/tmp/hp1020`）。

---

## 构建流程

工作流文件：[`.github/workflows/X86_64-OpenWrt.yml`](.github/workflows/X86_64-OpenWrt.yml)

### 触发方式

- **定时触发**：cron `0 21 * * THU`（UTC 周四 21:00 = 北京时间周五 05:00）
- **手动触发**：Actions 页面选择 `OpenWrt_X86-X64` → `Run workflow`

### 主要步骤

1. **环境准备**：`ubuntu-24.04` 上检查 CPU/内存/磁盘，清理预装软件并编译依赖，通过 `easimon/maximize-build-space` 扩展构建空间（swap 1024 MB）。
2. **拉取源码**：`actions/checkout@v7.0.1` 检出本仓库；克隆 `coolsnowwolf/lede` 的 `master` 分支到 `openwrt/`，并记录上游最新 commit 信息供 Release 说明使用。
3. **参数配置**：将 `configs/x86_64.config` 复制为 `openwrt/.config` 并执行 `make defconfig`，解析出 `CONFIG_TARGET_BOARD` / `CONFIG_TARGET_SUBTARGET` 作为缓存键。
4. **缓存工具链**：使用 `HiGarfield/cachewrtbuild@main` 按 `lede-master-x86-64` 缓存构建产物（`ccache: false`），可通过 `CACHE_TOOLCHAIN` 开关。
5. **更新 feeds 与自定义源**：把本仓库 `files/` 移入 `openwrt/files/`，执行 `./scripts/feeds update -a` → [`scripts/diy-pat1.sh`](scripts/diy-pat1.sh) → `./scripts/feeds install -a`。
6. **加载自定义配置**：执行 [`scripts/diy-pat2.sh`](scripts/diy-pat2.sh) 处理 feeds 同名包冲突；再次复制 `.config`；依次运行 `preset-clash-core.sh amd64`、`preset-terminal-tools.sh`、`theme-setting.sh`，最后 `make defconfig`。
7. **下载与编译**：`make download -j8` 并清理小于 1 KB 的损坏下载文件；复制 `init-settings.sh` 为 `files/etc/uci-defaults/99-init-settings` 后执行 `make -j$(nproc)`，失败时依次回退 `make -j1` 与 `make -j1 V=s` 输出详细错误，任何一步失败都会让 workflow 报错退出。
8. **整理与发布**：收集 `sha256sums` 和 `build.config`；按 `UPLOAD_BIN_DIR` 决定是否上传整个 `bin/` 目录，按 `FIRMWARE_RELEASE` 决定发布 Release 还是上传固件 Artifact。

### 关键脚本职责

| 文件 | 执行时机 | 作用 |
| --- | --- | --- |
| `scripts/diy-pat1.sh` | `feeds update -a` 之后 | 修改默认 IP/时区/Shell/版本/连接数，移除 feeds 旧包，克隆自定义插件与主题，修复 iStore 中文与第三方 Makefile 路径 |
| `scripts/diy-pat2.sh` | `feeds install -a` 之后 | 防残留清理第三方 `luci-app-adguardhome`、清理 feeds 中同名的 `lucky`、剔除上游默认启用的 `luci-theme-design` 与 `luci-app-ssr-plus`，瘦身后 OpenClash 的 `keep.d` 备份规则 |
| `scripts/preset-clash-core.sh` | 加载自定义配置阶段 | 下载 OpenClash Smart 内核（`linux-amd64-v1` 兼容版，构建时执行 `-v` 自检）到 `files/etc/openclash/core/clash_meta` |
| `scripts/preset-terminal-tools.sh` | 加载自定义配置阶段 | 预置 oh-my-zsh 及插件与 `.zshrc` |
| `scripts/theme-setting.sh` | 加载自定义配置阶段 | 用仓库根目录 `background.jpg` 替换 Argon 主题背景图 |
| `scripts/init-settings.sh` | 首次启动（uci-defaults） | 仅首次安装时设置 Argon 为默认主题 |
| `scripts/restore-adguardhome.sh` | 设备端手动执行（不参与编译，不进固件） | 恢复作者设备的 AdGuardHome DNS 分流规则、LuCI 菜单跳转与升级保留项 |
| `scripts/011-fix-mbo-modules-build.patch` | `diy-pat1.sh` 中 | 修复 hostapd 的 MBO 模块编译报错 |

---

## 自定义修改

| 想改什么 | 改哪里 |
| --- | --- |
| 增删默认插件、分区大小 | `configs/x86_64.config`，然后重新触发构建 |
| 默认 IP / 时区 / Shell / 版本 / 上游克隆源 | `scripts/diy-pat1.sh` |
| feeds 同名包冲突处理 | `scripts/diy-pat2.sh` |
| Argon 背景图 | 替换根目录 `background.jpg`（保持非空 JPG 即可） |
| 首次开机初始化动作 | `scripts/init-settings.sh` |
| 恢复作者设备的 AdGuardHome DNS 分流 | `scripts/restore-adguardhome.sh`（仅路由器本机执行） |
| 升级时保留哪些文件 | `files/etc/sysupgrade.conf` |
| 缓存、上传 bin、发布 Release、定时计划 | `.github/workflows/X86_64-OpenWrt.yml` 的 `env` 与 `on` 段 |

---

## 致谢

本项目的固件构建与功能实现借鉴了以下开源项目，感谢各位作者的贡献：

**基础源码与构建框架**

- [coolsnowwolf/lede](https://github.com/coolsnowwolf/lede)
- [kxdn3/OpenWrt-haiibo](https://github.com/kxdn3/OpenWrt-haiibo)
- [immortalwrt/luci](https://github.com/immortalwrt/luci)
- [Lienol/openwrt-package](https://github.com/Lienol/openwrt-package)
- [easimon/maximize-build-space](https://github.com/easimon/maximize-build-space)
- [HiGarfield/cachewrtbuild](https://github.com/HiGarfield/cachewrtbuild)
- [softprops/action-gh-release](https://github.com/softprops/action-gh-release)

**网络、代理与去广告**

- [vernesong/OpenClash](https://github.com/vernesong/OpenClash)
- [AdguardTeam/AdGuardHome](https://github.com/AdguardTeam/AdGuardHome)（由 OpenWrt `feeds/packages/net/adguardhome` 打包）
- [sbwml/luci-app-mosdns](https://github.com/sbwml/luci-app-mosdns)
- [pymumu/luci-app-smartdns](https://github.com/pymumu/luci-app-smartdns) / [pymumu/openwrt-smartdns](https://github.com/pymumu/openwrt-smartdns)
- [xiaorouji/openwrt-passwall](https://github.com/xiaorouji/openwrt-passwall)
- [ilxp/luci-app-ikoolproxy](https://github.com/ilxp/luci-app-ikoolproxy)
- [destan19/OpenAppFilter](https://github.com/destan19/OpenAppFilter)

**存储、组网与应用**

- [linkease/istore](https://github.com/linkease/istore) / [linkease/nas-packages](https://github.com/linkease/nas-packages) / [linkease/nas-packages-luci](https://github.com/linkease/nas-packages-luci)
- [gdy666/luci-app-lucky](https://github.com/gdy666/luci-app-lucky)
- [EasyTier/luci-app-easytier](https://github.com/EasyTier/luci-app-easytier)
- [lisaac/luci-app-diskman](https://github.com/lisaac/luci-app-diskman)
- [sirpdboy/netspeedtest](https://github.com/sirpdboy/netspeedtest) / [sirpdboy/luci-app-ddns-go](https://github.com/sirpdboy/luci-app-ddns-go)
- [tty228/luci-app-wechatpush](https://github.com/tty228/luci-app-wechatpush)
- [Jason6111/luci-app-netdata](https://github.com/Jason6111/luci-app-netdata)
- [esirplayground/luci-app-poweroff](https://github.com/esirplayground/luci-app-poweroff)
- [wanghlstar/luci-app-vnt2web](https://github.com/wanghlstar/luci-app-vnt2web)

**主题与终端**

- [herofence/luci-theme-argon](https://github.com/herofence/luci-theme-argon) / [herofence/luci-app-argon-config](https://github.com/herofence/luci-app-argon-config)
- [y9858/luci-theme-opentomcat](https://github.com/y9858/luci-theme-opentomcat)
- [ohmyzsh/ohmyzsh](https://github.com/ohmyzsh/ohmyzsh)
- [zsh-users/zsh-autosuggestions](https://github.com/zsh-users/zsh-autosuggestions) / [zsh-users/zsh-syntax-highlighting](https://github.com/zsh-users/zsh-syntax-highlighting) / [zsh-users/zsh-completions](https://github.com/zsh-users/zsh-completions)
