# AutoBuild-OpenWrt

> ImmortalWrt x86_64 定制固件 · 基于 P3TERX Actions-OpenWrt 与 Hyy2001X AutoBuild-Actions 二次开发
>
> 默认主题：**Flux**（遥测风格仪表盘，内置中英双语）

---

## 构建状态 / 下载

|   序号    |     X86设备  |   X86设备编译状态及下载链接 |   插件配置   | 备注说明   |
| :-----------------: | :-------------: |:-----------------: | :-----------------: |  :-----------------: | 
| 1 | [![](https://img.shields.io/badge/WayneSG%40OpenWrt-X86__64(ImmortalWrt_25.12)-lightgrey)](https://github.com/waynesg/AutoBuild-OpenWrt/blob/main/.github/workflows/build_x64_Immortal_25.12.yml) | [![](https://github.com/waynesg/AutoBuild-OpenWrt/actions/workflows/build_x64_Immortal_25.12.yml/badge.svg)](https://github.com/waynesg/AutoBuild-OpenWrt/actions/workflows/build_x64_Immortal_25.12.yml) | [![](https://img.shields.io/badge/编译-配置-orange.svg)](https://github.com/waynesg/AutoBuild-OpenWrt/blob/main/build/Immortalwrt-25.12/.config) | ![](https://img.shields.io/github/last-commit/waynesg/AutoBuild-OpenWrt.svg) |
| 2 | [![](https://img.shields.io/badge/WayneSG%40OpenWrt-X86__64(ImmortalWrt_24.10)-lightgrey)](https://github.com/waynesg/AutoBuild-OpenWrt/blob/main/.github/workflows/build_x64_Immortal_24.10.yml) | [![](https://github.com/waynesg/AutoBuild-OpenWrt/actions/workflows/build_x64_Immortal_24.10.yml/badge.svg)](https://github.com/waynesg/AutoBuild-OpenWrt/actions/workflows/build_x64_Immortal_24.10.yml) | [![](https://img.shields.io/badge/编译-配置-orange.svg)](https://github.com/waynesg/AutoBuild-OpenWrt/blob/main/build/Immortalwrt/.config) | ![](https://img.shields.io/github/last-commit/waynesg/AutoBuild-OpenWrt.svg) |

固件产物上传到本仓库 Releases；`.config` 以 artifact 形式保留。点上方徽章可进入对应 Actions 页面手动触发（workflow_dispatch）或查看历史构建。

---

## 固件特性

- **上游**：ImmortalWrt `openwrt-25.12` / `openwrt-24.10`，目标 `x86_64 / generic`，固件版本号按编译日期自动生成（`vYYYY.MM.DD`）。
- **默认主题 Flux**：24.10 / 25.12（含 Docker 版）统一使用 `waynesg/luci-theme-flux`，全屏遥测仪表盘、实时流量/无线/客户端状态、明暗双模式，内置中英文语言包（无需单独 i18n 包）。
- **在线更新**：集成 `luci-app-autoupdate` 与 `/bin/AutoUpdate.sh`，LuCI 内提供带真实阶段进度的升级状态卡片。
- ** appliances / 常用插件**：OpenClash、Passwall2、ZeroTier、OpenVPN、DDNS、SmartDNS、ttyd、文件管理、Docker（Dockerman）、盒子助手（boxadb）等。
- **网络默认值**：诊断地址改为 `www.baidu.com`；`nf_conntrack_max=65535`；ttyd 免登录；移除 apk 包管理器登录提示。
- **配套仓库**：`waynesg/luci-app-autoupdate`（在线更新插件源码，含美化进度条与 status 端点）。

---

## 仓库结构

```
.github/workflows/
  build_x64_Immortal_25.12.yml        # 25.12 主线，每月 1 日定时编译
  build_x64_Immortal_25.12_Docker.yml # 25.12 Docker 版（.config-docker），每月 1 日定时
  build_x64_Immortal_24.10.yml        # 24.10 分支，每月 1 日定时编译
  compile.yml                         # 泛型编译入口，relevance/start 变更时触发

build/
  Immortalwrt-25.12/   # 25.12：settings.ini / .config / .config-docker / diy-part.sh / patches / resources / files
  Immortalwrt/         # 24.10：同上（无 Docker 配置）
  common/              # 公共脚本：AutoUpdate.sh、AutoBuild_Tools.sh、common.sh、upgrade.sh、autoupdate-*.lua 等

build/<分支>/resources/  diy-repo-script.sh（拉取第三方插件源）、apply-patches.sh、
                         preset-clash-core.sh、fix-feed-dependencies.sh、openvpn-server-defaults.sh 等
build/<分支>/files/      直接覆盖到固件的 rootfs 文件（主题资源、uci-defaults、字体/图标脚本等）
```

**关键机制**
- `diy-repo-script.sh`：克隆/更新 `kiddin9`、`fw876`、`Lienol`、`sbwml` 等插件源。
- `diy-part.sh`：插件重命名、菜单归类排序、OpenVPN/Subconverter/Clash 适配等编译前定制。
- `files/`：以目录结构覆盖固件文件（网络接口名迁移等 uci-defaults）；主题本身由 `diy-repo-script.sh` 克隆 `waynesg/luci-theme-flux` 后执行 `node build.js` 生成 `dist/luci-theme-flux/` 打包树，再复制到 `package/waynesg/luci-theme-flux/` 参与编译（上游仓库的 `dist/` 默认被 gitignore，因此这一步必不可少）。
- `common.sh` 的 `Diy_all()`：在 `REGULAR_UPDATE=true` 时克隆在线更新插件，并用 `build/common/autoupdate-cbi.lua`、`autoupdate-controller.lua` 覆盖源码，保证编译出的固件自带美化进度条。

---

## 自行编译

### GitHub Actions（推荐）

1. Fork 本仓库。
2. 进入 Actions，选择对应工作流（25.12 / 25.12 Docker / 24.10）。
3. 点击 **Run workflow** 手动触发；或等待每月 1 日的定时任务。
4. 编译完成后在 Actions 页面下载固件与 `.config` artifact，或在 Releases 获取固件。

修改配置：编辑 `build/<分支>/.config`（Docker 版编辑 `.config-docker`）；定制逻辑改 `diy-part.sh`；需要固化的额外文件放入 `build/<分支>/files/` 对应路径。

### 本地编译

```bash
git clone https://github.com/waynesg/AutoBuild-OpenWrt.git
cd AutoBuild-OpenWrt
# 参照 .github/workflows/build_x64_Immortal_25.12.yml 的环境与步骤：
# 安装依赖 → 初始化环境 → 按 settings.ini 拉取源码 → 复制 .config 与 build 目录 → make defconfig && make -j
```

---

## 固件内工具

### 在线更新固件

```bash
bash /bin/AutoUpdate.sh             # 保留配置更新
bash /bin/AutoUpdate.sh -F          # 强制下载云端最新固件并保留配置更新
bash /bin/AutoUpdate.sh -n          # 不保留配置更新
bash /bin/AutoUpdate.sh -g          # 切换其它作者固件（前提：对方固件也带定时更新插件）
bash /bin/AutoUpdate.sh -c          # 更换 GitHub 地址
bash /bin/AutoUpdate.sh -t          # 测试模式（只运行不安装）
bash /bin/AutoUpdate.sh -h          # 帮助信息
```

LuCI 路径：**系统 → 在线更新**。升级状态卡片会按 8 个阶段显示真实进度，完成后可查看日志。

<img width="514" alt="image" src="https://user-images.githubusercontent.com/82129072/195095833-fd593e25-8310-43fe-9e91-4836bcb6ee2a.png">

### 固件工具箱 tools

SSH 或 TTYD 终端执行 `tools` 或 `bash /bin/AutoBuild_Tools.sh` 启动。

- USB 扩展内部空间
- Samba 相关设置
- 打印端口占用详细列表
- 打印所有硬盘信息
- 网络检查（基础网络 / Google 连接检测）
- AutoBuild 固件环境修复
- 系统信息监控
- 打印在线设备列表

### 主题相关

- 默认主题由 Flux 包自带的 `uci-defaults/30_luci-theme-flux` 设置（首次安装或仍为 bootstrap 时切到 Flux，升级不会覆盖用户已选主题）；配置存于 `/etc/config/flux`，主题内设置抽屉可改，升级与 sysupgrade 均保留。
- 源码与构建说明见 [waynesg/luci-theme-flux](https://github.com/waynesg/luci-theme-flux)；本仓库只负责把生成的打包树纳入编译。

---

## 感谢

- [P3TERX Actions-OpenWrt](https://github.com/P3TERX/Actions-OpenWrt) — 自动编译脚本
- [Hyy2001X AutoBuild-Actions](https://github.com/Hyy2001X/AutoBuild-Actions) — 定时更新脚本
- ImmortalWrt 团队及各插件作者
