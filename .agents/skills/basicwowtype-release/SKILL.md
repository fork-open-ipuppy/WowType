---
name: basicwowtype-release
description: Trigger and verify the GitHub Actions release of a universal BasicWowType macOS installer. Use when asked to package or publish BasicWowType to GitHub Releases; not for the local WowType Dev package.
---

# 发布 BasicWowType macOS 安装包

在本仓库 `master` 上使用 `.github/workflows/basicwowtype-release.yml`。先确认要发布的提交已推送到 fork 的 `master`；工作流只使用远程已提交代码，不包含本地未提交改动。确认版本号只含数字和点，且 `basic-v<版本号>` 标签及 Release 不存在；用户未指定版本时，根据已有版本和日期选择一个未使用的版本。

通过 GitHub Actions 页面或已认证的 GitHub API 手动运行该工作流，分支选 `master`，填写 `version`；不要使用 `gh` 命令。触发前确认仓库 Actions 已启用且工作流存在。不要通过创建或推送标签触发上游的多平台发布工作流。

等待工作流完成，检查 `BasicWowType-<版本号>-macos.pkg`、`SHA256SUMS` 和 `basic-v<版本号>` Release；构建脚本及 `macos/check-basic-package.sh` 会检查双架构、签名、输入源标识和自检。向用户报告 Release 链接、版本、结果与未公证状态。失败时报告实际错误，不要声称已发布；工作流因版本已存在而拒绝时不要覆盖已有 Release。
