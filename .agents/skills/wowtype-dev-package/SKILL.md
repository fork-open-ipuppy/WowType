---
name: wowtype-dev-package
description: Build a locally installable WowType macOS development package. Use when asked to build or package the development version, not for production releases.
---

# WowType macOS 开发包

在 WowType 仓库根目录运行 `macos/build-dev.sh [数据目录] [输出目录]`。不指定数据目录时，脚本从本机正式版 WowType 的应用资源提取词库；如果没有，提供 `scripts/make-data.sh` 和 `scripts/make-wubi.sh` 生成的数据目录。默认输出到 `dist/macos-dev`，架构为当前 Mac 架构。通过 `WOWTYPE_VERSION` 指定数字版本，或用默认的项目版本、日期和序号；通过 `WOWTYPE_MACOS_ARCHS` 指定架构。

开发版 bundle ID 固定为 `io.github.gloridust.inputmethod.WowType.Dev`，与正式版区分；只提供一个名为 `WowType Dev` 的输入源，在应用设置中切换拼音和五笔。用户数据目录仍共享。脚本只构建安装包，不执行安装或启动。覆盖安装保留输入源的启用状态，安装后登记、尝试切换并刷新输入法菜单。告知用户产物路径、版本、架构，以及包未经 Apple 公证。除非用户另有要求，不提交、推送或发布。
