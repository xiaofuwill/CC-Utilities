# 来源与许可声明 — SmartSorter 物品整理程序

**项目分支**：<code>smart-sorter</code>　**仓库**：[CC 实用程序](https://github.com/xiaofuwill/CC-Utilities)

## AI 开发声明

根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。

## 来源

- 来源目录：桌面 <code>仓库整理1.2.1/SmartSorter/</code>（15 个文件），原始路径完整保留在本分支 <code>originals/</code>。
- 源码 README 自述：本程序从 A.E.G.I.S. 整合包 <code>computer/20_storage/20_0_inventory.lua</code> 的 <code>optStore</code>（第 108–226 行）抽出并重写；测试基准中把 A.E.G.I.S. optStore 原样移植进 mock 作为对比。
- A.E.G.I.S. 整合包及其许可证未随本仓库提供，未独立核实。若 A.E.G.I.S. 的条款适用于抽取/重写部分，则以上游条款为准；本仓库整体按 GPL-3.0 发布（见 <code>LICENSE</code>）。

原始文件按桌面来源路径保存在本分支 <code>originals/</code>；<code>versions/</code> 下为从原件复制或从原 ZIP 解压得到的可部署文件。归档新增的 README/PROTOCOL/CHANGELOG/NOTICE/SOURCE-MAP 等说明文档不属于原始资料。完整路径映射见 [SOURCE-MAP.md](SOURCE-MAP.md)。

## 第三方组件

仓库中的程序涉及 Minecraft、ComputerCraft / CC:Tweaked、Create、Advanced Peripherals、AEGIS、Kaleidoscope Tavern 等模组或整合包，仅通过其公开接口或名称引用；这些模组、整合包及其源码不在本仓库中，其名称、接口与相关权利归各自作者所有。本仓库不包含任何第三方模组的二进制文件。

## 许可证

本分支按 GNU General Public License v3.0（GPL-3.0）发布，全文见 [LICENSE](LICENSE)。本仓库不包含第三方模组或整合包的二进制/源码；相关名称与接口归其各自作者所有。

## 安全与隐私

原始资料中可能保留历史本机路径、局域网地址、示例配置与占位 token（例如 <code>ghp_xxxxxxxxxx</code>、<code>github_pat_</code> 占位文案）；本仓库未发现真实可用凭据。请勿将运行时生成的配置（如 <code>git_upload_cfg.json</code>、<code>player_config</code>、<code>recipes.json</code>）或其真实 token 提交到任何仓库。

根仓库的总声明见 [NOTICE.md（main 分支）](https://github.com/xiaofuwill/CC-Utilities/blob/main/NOTICE.md)。
