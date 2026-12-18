# WowType 二次开发版

本仓库基于 [Gloridust/WowType](https://github.com/Gloridust/WowType) 的开源代码进行二次开发。WowType 是一款支持拼音、双拼、五笔等输入方式的输入法，提供 macOS、Linux 和 Windows 版本。

本仓库目前主要关注 **macOS 上的五笔输入体验**，包括自定义五笔码表、候选排序学习和日期时间输入，并维护 macOS 安装包及更新流程。

原项目的介绍、正式版下载和使用说明请参阅 [官方仓库](https://github.com/Gloridust/WowType)。官方发布的安装包不包含本仓库尚未合入上游的改动；要使用这些改动，需要使用本仓库代码构建的版本。

本文对照官方 `main` 的 `ac5b98ba`（版本 0.7.18）整理。本仓库以 `master` 为主要开发分支；上游或本仓库更新后，实际差异可能变化。

## 本仓库新增的功能

### 导入和管理五笔码表（macOS）

在「设置 → 输入」的词库区域，可以导入自己的五笔码表、备份当前码表，或恢复 WowType 自带码表。

也可以使用我整理的 [五笔 86 词库](https://github.com/puppy-ai-project/wubi-dict)：下载仓库中的 `wubi86.tsv`，然后在此处选择导入。词库的数据来源及使用范围请参阅该仓库的说明。

- 码表使用 UTF-8 TSV 格式，每行依次为 `编码<TAB>词语<TAB>频次`；编码为 1～4 个 `a`～`y` 字母，以 `#` 开头的注释行会被跳过。
- 导入前会校验整份文件，格式有误时不会覆盖现有码表。替换已有自定义码表前，会自动创建带时间戳的备份。
- 自定义码表保存在 `~/Library/Application Support/WowType/wubi86.tsv`，优先于应用自带码表。应用升级或覆盖安装不会覆盖该文件，码表修改后下次输入时生效。

### 五笔候选排序学习

五笔复用输入法已有的本地选词学习记录，根据最近选择和使用热度调整候选顺序。热度会随时间衰减，长期不使用的词会逐渐回到码表顺序；自定义词仍优先显示，精确匹配和补全候选分别排序。

例如，输入 `rwud` 后选择第二个候选「推送」，下次输入相同编码时，选过的词会优先显示。五笔上屏后按退格，也会保留这次选词学习记录。学习记录保存在本机，可以在重启后继续使用。

### 五笔动态日期和时间

输入下列五笔编码时，候选中会按本地时间实时生成日期或时间。默认从第三个候选位置插入；如果前面的普通候选不足两个，则紧接已有候选显示。

| 五笔编码 | 动态候选 |
| --- | --- |
| `jfuj`、`gmdh` | 当前日期时间 `yyyy-mm-dd hh:mm:ss`、当前日期 `yyyy-mm-dd`、当前时间 `hh:mm:ss` |
| `jjad`、`wygd`、`wyjj`、`ivjj` | 当前日期 `yyyy-mm-dd` |
| `uegd` | 前天的日期 `yyyy-mm-dd` |
| `jtgd` | 昨天的日期 `yyyy-mm-dd` |
| `jegd` | 明天的日期 `yyyy-mm-dd` |
| `rggd` | 后天的日期 `yyyy-mm-dd` |

选择动态候选后，下次输入相同编码时，所选格式会排到第一位。输入法保存的是格式偏好，而不是固定的日期时间；各编码的偏好独立保存。相对日期支持跨月、跨年和闰年。

### macOS 安装包

本仓库的正式版输入源名为 `BasicWowType`，bundle ID 为 `com.withqq.inputmethod.BasicWowType`。它与官方 WowType 和本仓库开发版使用不同标识；用户数据仍保存在 `~/Library/Application Support/WowType`，各版本共享。

在 GitHub 的 **Actions → 发布 BasicWowType macOS 安装包 → Run workflow** 中选择 `master` 并填写未使用的数字版本号，即可构建同时支持 Apple Silicon 和 Intel 的安装包。勾选「仅发布 Apple Silicon」可单独构建 arm64 版本。构建、校验成功后，安装包和 SHA-256 校验文件会发布到本仓库的 [Releases](https://github.com/fork-open-ipuppy/WowType/releases)。该工作流需要在仓库启用 GitHub Actions 并允许工作流写入仓库内容。

也可以在 macOS 本机使用 `macos/build-basic.sh [数据目录] [输出目录]` 构建；不提供数据目录时，从本机官方版应用提取词库资源。安装包默认未经 Apple 签名和公证，首次安装可能需要在系统设置中允许打开。正式版可在设置中检查本仓库 Releases 的更新，下载时会验证 SHA-256。发布操作见 [发布 skill](.agents/skills/basicwowtype-release/SKILL.md)。

### macOS 开发版安装包

本仓库提供 `macos/build-dev.sh`，用于构建可安装的 `WowType Dev` 开发包。开发版 bundle ID 为 `com.withqq.inputmethod.BasicWowType.Dev`，提供一个输入源，拼音和五笔在设置中切换。开发版与正式版共享用户数据目录。

在 macOS 的仓库根目录执行：

```sh
# 默认使用本机正式版 WowType 的词库资源
macos/build-dev.sh

# 也可以指定包含词库及其许可证等文件的数据目录
macos/build-dev.sh /path/to/data
```

安装包默认生成在 `dist/macos-dev/`，使用当前 Mac 的架构。可以通过 `WOWTYPE_VERSION` 指定版本号，通过 `WOWTYPE_MACOS_ARCHS` 指定架构。开发包默认未经 Apple 公证。完整构建说明见 [开发包说明](.agents/skills/wowtype-dev-package/SKILL.md)。

## 修复的问题

- **macOS 开发版覆盖安装后输入法菜单异常**：保留已启用的开发输入源，安装完成后尝试启用、切换输入源并刷新菜单。
- **macOS 语音关闭时快捷键仍唤出语音**：语音模型未下载、设置界面显示关闭时，快捷键不再拦截按键或弹出语音提示；语音开关关闭时快捷键同样无效。

相关功能和修复包含对应测试。本仓库还将 macOS Finder 生成的 `.DS_Store` 加入了忽略列表。

## 更多文档

- [安装说明](docs/INSTALL.md)
- [使用说明](docs/USAGE.md)
- [配置与数据文件](docs/CONFIG.md)
- [开发和移植说明](docs/PORTING.md)

## 致谢与许可证

感谢 [WowType 原项目及其贡献者](https://github.com/Gloridust/WowType)提供开源代码。本仓库沿用原项目的代码许可证：MIT 或 Apache-2.0，使用者可任选其一。词库、模型等数据可能使用不同许可证，具体请查看项目和安装包中的相关许可证及来源说明。
