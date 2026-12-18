# OpenWrt Argon Liquid Glass

> 为 OpenWrt `luci-theme-argon` 打造的 **iOS 26 液态玻璃（Liquid Glass）** 全套视觉增强主题 —— 覆盖**登录页 + 后台全套菜单/卡片/顶栏/进度条/弹窗**，支持 **浅色水晶玻璃 / 深色黑金玻璃 / 跟随系统** 三模式，一键自动适配 **Argon `3.x` 与 `2.x`**。

[![License](https://img.shields.io/badge/License-Apache--2.0-blue.svg)](LICENSE)
[![Argon](https://img.shields.io/badge/luci--theme--argon-2.x%20%7C%203.x-6366f1.svg)](#兼容性)
[![Platform](https://img.shields.io/badge/OpenWrt-23.05%20%7C%2024.10%20%7C%2025.12%2B-00b5e2.svg)](#兼容性)
[![LINUX DO](https://img.shields.io/badge/Community-LINUX%20DO-0f172a.svg)](https://linux.do)

---

## 预览效果

### 登录界面（黑金 4K 立体 OpenWrt 壁纸 + 悬浮液态玻璃登录卡）

![OpenWrt Liquid Glass Login](docs/preview-login.jpg)

### 后台界面（iOS 26 水晶玻璃悬浮菜单 + 3D 凸面悬停胶囊）

![OpenWrt Liquid Glass Dashboard](docs/preview-dashboard.jpg)

---

## 核心特性

- **iOS 26 液态玻璃登录页**
  - 左侧悬浮大圆角通透玻璃卡片（`backdrop-filter` 光学折射 + 顶部弯月高光 + 底部香槟金反光）
  - 内凹玻璃胶囊输入框（兼容 Chrome 自动填充，不再出现丑陋的白色/黄色底框）
  - 24K 香槟金磨砂玻璃登录按钮 + 配套原创 OpenWrt 黑金立体 4K 壁纸（`3840×2160`，仅 ~520 KB）与同心三弧矢量图标
- **全套后台液态玻璃重塑**
  - 悬浮圆角玻璃侧边栏 + 黑金圆角方形 OpenWrt 图标 + 渐变标题（自动读取路由器主机名，默认 `OpenWrt`）
  - 侧边栏菜单支持 **3D 凸面液态玻璃悬停胶囊**、清晰彩色分类图标与丝滑层级过渡
  - 通透顶栏、半透明毛玻璃信息卡片、光泽圆角进度条、玻璃分段标签页、毛玻璃弹窗与下拉菜单
  - 完整适配手机端 / 平板响应式布局
- **双色模式无缝切换**
  - **浅色水晶玻璃（Daylight Crystal Glass）** + **深色黑金玻璃（Obsidian Champagne Glass）** + **跟随系统**
  - Argon `3.x` 原生联动右上角外观切换按钮；Argon `2.x` 自动注入 `◐ / ☀ / ☾` 一键切换按钮
- **零风险安装 & 无损卸载**
  - 纯 POSIX `/bin/sh` 编写，兼容 BusyBox，不挑 CPU 架构（`x86_64` / `aarch64` / `armv7` / `mips` 通吃）
  - 自动识别 Argon `3.x` 与 `2.x`，采用**最小化补丁注入**而非整包覆盖，最大程度兼容各发行版魔改 Argon
  - 自动备份原模板，安装后自动执行 `ucode -T -c` 语法校验，异常自动回滚，绝不弄坏 LuCI

---

## 快速安装

> 前提：路由器已安装并启用 **ucode 版 `luci-theme-argon`**（OpenWrt `23.05+` / ImmortalWrt / iStoreOS `24.10+`）。

### 方式一：下载离线包安装（推荐，无需路由器连外网）

前往本仓库右侧 **[Releases 页面](https://github.com/kenxu888/argon-liquid-glass/releases/latest)** 下载 `argon-liquid-glass-v1.0.0.tar.gz`（OpenWrt 原生 `tar` 即可解压，也提供 `.zip` 版），通过 WinSCP / 网页文件传输上传到路由器 `/tmp` 目录，SSH 执行：

```sh
cd /tmp
tar -xzf argon-liquid-glass-v1.0.0.tar.gz
cd argon-liquid-glass-v1.0.0
sh install.sh
```

> 卸载同样离线可用：进入解压目录执行 `sh uninstall.sh` 即可无损还原。

### 方式二：一行命令远程安装（路由器可联网）

```sh
wget -qO- https://raw.githubusercontent.com/kenxu888/argon-liquid-glass/main/install.sh | sh
```

如果国内直连 GitHub 较慢，可指定镜像前缀：

```sh
MIRROR="https://gh-proxy.com/" wget -qO- https://gh-proxy.com/https://raw.githubusercontent.com/kenxu888/argon-liquid-glass/main/install.sh | sh
```

### 方式三：本地 Clone 安装

```sh
git clone https://github.com/kenxu888/argon-liquid-glass.git /tmp/argon-liquid-glass
cd /tmp/argon-liquid-glass
sh install.sh
```

### 可选参数

```sh
# 保留你自己的登录壁纸，仅安装液态玻璃样式与 OpenWrt 图标
sh install.sh --no-wallpaper

# 保留 Argon 原有的必应/在线壁纸开关
sh install.sh --keep-online-bg

# 自定义左上角显示的品牌文字（默认自动读取系统主机名，如 OpenWrt）
sh install.sh --brand "OpenWrt"
```

安装完成后，在浏览器中按 **`Ctrl + F5`**（macOS 按 **`Cmd + Shift + R`**）强制刷新即可生效。

---

## 一键无损卸载

```sh
sh uninstall.sh
```

卸载脚本会自动还原安装前备份的原始 Argon 模板与壁纸配置，清理所有新增 CSS / 图标 / 壁纸文件及 LuCI 缓存，恢复至原版 Argon。

---

## 自定义壁纸与图标

- **更换登录壁纸**：将你的图片放进 `/www/luci-static/argon/background/`（并在「系统 → Argon 主题设置」中将壁纸来源设为「内建 / 本地」），删除或替换同目录下的 `openwrt-gold-4k.jpg` 即可。
- **更换左上角图标**：替换 `/www/luci-static/argon/img/openwrt-icon.svg`（建议 `128×128` 透明底 SVG）。
- **Argon 升级后重新生效**：如果通过 `opkg` / `apk` 升级了 `luci-theme-argon`，重新执行一次 `sh install.sh` 即可自动基于新版模板重新注入。

---

## 兼容性

| 组件 / 发行版 | 支持状态 | 说明 |
| :--- | :---: | :--- |
| `luci-theme-argon` `3.x`（如 `3.1.4`） | ✅ 完整支持 | 自动识别 `head.ut`，原生联动外观切换 |
| `luci-theme-argon` `2.x`（如 `2.4.x` / `2.3.x` ucode） | ✅ 完整支持 | 自动识别 `header.ut`，自动注入 `◐/☀/☾` 模式切换 |
| OpenWrt `23.05` / `24.10` / `25.12+` / ImmortalWrt | ✅ 完整支持 | ucode LuCI 模板引擎，不限 CPU 架构（x86 / ARM64 / ARMv7 / MIPS） |
| iStoreOS `24.10+`（ucode 版 Argon） | ✅ 支持 | 登录页、侧边栏菜单、顶栏与原生 LuCI 页面生效；首页 / 向导 / iStore 商店等独立前端页保留原有样式 |
| OpenWrt `22.03` / iStoreOS `22.03` / Lean LEDE（Lua `.htm` 版） | ❌ 暂不支持 | 安装脚本会自动检测并安全退出，不会改动任何文件 |

---

## 目录结构

```text
.
├── assets/
│   ├── openwrt-gold-4k.jpg                # 4K 黑金立体 OpenWrt 登录壁纸 (3840x2160)
│   └── openwrt-icon.svg                   # 24K 香槟金 OpenWrt 矢量图标
├── docs/
│   ├── preview-login.jpg                  # 登录页预览图
│   └── preview-dashboard.jpg              # 后台菜单预览图
├── themes/
│   ├── argon-3.x/
│   │   ├── argon-liquid-glass-login.css   # Argon 3.x 登录页液态玻璃样式
│   │   └── argon-liquid-glass-dashboard.css # Argon 3.x 后台液态玻璃样式
│   └── argon-2.x/
│       ├── argon-liquid-glass-login.css   # Argon 2.x 登录页液态玻璃样式
│       └── argon-liquid-glass-dashboard.css # Argon 2.x 后台液态玻璃样式
├── install.sh                             # 自动适配一键安装脚本
├── uninstall.sh                           # 无损还原卸载脚本
├── LICENSE                                # Apache License 2.0
├── NOTICE                                 # 上游致谢与商标声明
└── README.md
```

---

## 社区与友情链接

- [LINUX DO](https://linux.do) — 真诚、友善、团结、专业，共建你我引以为荣之社区（欢迎来 L 站交流反馈与分享自定义壁纸）

---

## 致谢与协议

- 本项目基于 [jerrykuku/luci-theme-argon](https://github.com/jerrykuku/luci-theme-argon) 进行视觉增强，遵循 **Apache License 2.0** 协议开源，详见 [LICENSE](LICENSE) 与 [NOTICE](NOTICE)。
- `OpenWrt` 为 Software in the Public Interest, Inc. (SPI) 的注册商标；本项目为社区开源主题美化扩展，与 OpenWrt 官方无隶属关系。
