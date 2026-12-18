# 来源与许可声明（NOTICE）

**仓库**：CC 实用程序（CC Utilities） — https://github.com/xiaofuwill/CC-Utilities

## AI 开发声明

根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 **AI 开发**（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。部分原始源码头部带有 “created by Trae AI” 等由生成工具写入的字样；本仓库统一按 AI 开发生成说明标注。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。

## 来源与归档范围

- 全部内容整理自作者 2026 年的 13 项桌面资料：<code>仓库整理1.2.1/</code>（SmartSorter）、<code>schematic-craft-ui.zip</code>、<code>schematic_ui.lua</code>、<code>CC门禁/</code>、<code>CC警报器（旧版）/</code>、<code>git_upload.lua</code>、<code>inspectPackage.lua</code>、<code>gh_test.lua</code>、<code>ptrack.lua</code>、<code>factory_recipes.json</code>、<code>keep_trigger.lua</code>、<code>酒桶监控逻辑/</code>、<code>海龟项目汇总/</code>。
- 13 项输入共 115 个文件全部逐字节归档到 21 个项目分支的 <code>originals/</code>；归档新增的 README/PROTOCOL/CHANGELOG/SOURCE-MAP 等说明文档由整理者生成，不属于原始资料。详细映射见 [docs/SOURCES.md](docs/SOURCES.md)。
- <code>SmartSorter</code> 的 README 自述其 <code>sort.lua</code> 从 A.E.G.I.S. 整合包内置脚本的 <code>optStore</code> 逻辑抽取重写；AEGIS 主电脑源码/整合包不在本仓库。多个工具与 AEGIS 主电脑、Create、Advanced Peripherals 通过接口交互，但本仓库未复制这些外部项目的源码。
- 归档保留了桌面上的所有原始版本快照、重复副本与 ZIP；SmartSorter 只提供了 v1.2.1，未提供的早期版本没有补造。

## AI 与人工分工

按作者说明，本仓库所有程序、测试脚本、数据与初步文档基本由 AI 生成或辅助完成；人类作者负责需求、试玩反馈、版本取舍与部署。归档整理中新增的索引与协议说明同样由 AI 辅助整理，可能与源码存在出入；涉及行为的最终依据是 <code>originals/</code> / <code>versions/</code> 源码。

## 第三方组件

仓库中的程序涉及 Minecraft、ComputerCraft / CC:Tweaked、Create、Advanced Peripherals、AEGIS、Kaleidoscope Tavern 等模组或整合包，仅通过其公开接口或名称引用；这些模组、整合包及其源码不在本仓库中，其名称、接口与相关权利归各自作者所有。本仓库不包含任何第三方模组的二进制文件。

额外说明：<code>gh-recipe-tester</code> 与 <code>cc-git-uploader</code> 使用 GitHub 的公开 API/服务；<code>barrel-brew-monitor</code> 面向 Kaleidoscope Tavern 的酒桶；<code>schematic-remote-ui</code> 与 <code>aegis-keep-trigger</code>/<code>aegis-recipe-data</code> 面向 AEGIS。以上名称与实现归其各自作者所有。

## 许可证

本仓库整体按 GNU General Public License v3.0（GPL-3.0）发布，全文见 [LICENSE](LICENSE)。本仓库不包含 Minecraft、ComputerCraft/CC:Tweaked、Create、Advanced Peripherals、AEGIS、Kaleidoscope Tavern 或其它第三方模组的源码/二进制；原有外部组件的权利归其作者。

## 安全与隐私

原始资料中未发现真实可用的 GitHub token 或密码；出现的 <code>ghp_xxxxxxxxxx</code>、<code>github_pat_</code> 文案均为占位符。部分原始说明保留了历史本机路径、局域网地址（例如 <code>10.41.125.187:3000</code>）和测试坐标，仅用于保留原始上下文，不代表当前可访问的服务。使用时生成的真实凭据（<code>git_upload_cfg.json</code> 等）请勿提交或公开。
