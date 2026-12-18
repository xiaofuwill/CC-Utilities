# CC 实用程序（CC Utilities）

整理自作者 2026 年桌面的 ComputerCraft / CC:Tweaked 相关脚本、数据与工具。按项目拆分为独立分支；每个分支保留其原始文件与全部提供的版本，并按版本打 Git 标签与发布 Release。

> **AI 开发声明**：根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。

> **许可证**：GPL-3.0（[LICENSE](LICENSE)）。**来源声明**：[NOTICE.md](NOTICE.md)、[docs/SOURCES.md](docs/SOURCES.md)。

## 仓库组织

- <code>main</code> 分支：总览、协议索引、来源与版本约定；不存放程序文件。
- 每个项目一条独立 orphan 分支，分支内只有一个归档提交；版本标签指向该提交。
- 分支目录：

~~~text
CC-Utilities/                 （项目分支）
├─ README.md                  简介、版本、使用说明
├─ PROTOCOL.md                协议/接口、方向、配置与数据文件
├─ CHANGELOG.md               新旧版本与差异
├─ NOTICE.md / LICENSE        来源、AI 声明、第三方与 GPL-3.0
├─ SOURCE-MAP.md              原始路径 ↔ versions/ 文件
├─ SHA256SUMS.txt             originals/ 与 versions/ 的校验值
├─ versions/<版本>/           可直接取用的版本文件
└─ originals/<桌面相对路径>/  逐字节保留的原始文件（含 ZIP 与重复副本）
~~~

- 总索引：[协议与接口索引](docs/PROTOCOL-INDEX.md) · [来源与原始文件](docs/SOURCES.md) · [版本与发布约定](docs/VERSIONING.md)。
- 版本标签格式：<code>项目分支名-版本名</code>（例如 <code>smart-sorter-v1.2.1</code>）。版本名来自源码、文件名或归档快照日期，详见各分支 README。
- GitHub Releases：每个项目一个发布，附该项目的全部版本压缩包（氧化铜海龟为三阶段并列变体，使用聚合发布标签 <code>turtle-copper-miner-variants</code>）。

## 项目一览

### 物品整理与自动合成

| 项目 | 分支 | 版本（旧 → 新） | 接口类型 |
| --- | --- | --- | --- |
| [SmartSorter 物品整理程序](https://github.com/xiaofuwill/CC-Utilities/blob/smart-sorter/README.md) | <code>smart-sorter</code> | <code>v1.2.1</code> | CC 终端 CLI；容器/红石/有线调制解调器；排序配置与豁免容器 |
| [自动合成海龟 — 木桶学习配方（单源）](https://github.com/xiaofuwill/CC-Utilities/blob/turtle-autocraft-barrel/README.md) | <code>turtle-autocraft-barrel</code> | <code>v1</code> → <code>v2</code> | 海龟 3×3 合成、容器与红石；recipes.json |
| [自动合成主控电脑 — Advanced Computer 控制端](https://github.com/xiaofuwill/CC-Utilities/blob/turtle-autocraft-controller/README.md) | <code>turtle-autocraft-controller</code> | <code>snapshot-2026-08-10</code> | CC 外设网络（无 rednet）；autocraft_config.json、recipe.json；等待海龟网格产物 |
| [自动合成海龟 — 自学配方系列（木桶版 → E 键版 → 唤醒/上输入）](https://github.com/xiaofuwill/CC-Utilities/blob/turtle-autocraft-learn/README.md) | <code>turtle-autocraft-learn</code> | <code>v1</code> → <code>v3</code> → <code>v3.1</code> → <code>v3.1-up-into-bottom</code> | 海龟 3×3 自学（E 键）；容器与红石；recipes.json |
| [自动合成海龟 — 双源供料（前方 + 上方）](https://github.com/xiaofuwill/CC-Utilities/blob/turtle-autocraft-dual-source/README.md) | <code>turtle-autocraft-dual-source</code> | <code>v1</code> → <code>v2</code> | 前/上双源供料、来源标记、自动换源；recipes.json、front_marker |

### 原料处理与加工

| 项目 | 分支 | 版本（旧 → 新） | 接口类型 |
| --- | --- | --- | --- |
| [自动分解海龟 — 反复合成分解物品](https://github.com/xiaofuwill/CC-Utilities/blob/turtle-decompose/README.md) | <code>turtle-decompose</code> | <code>v1</code> → <code>v2</code> | turtle.craft 反复分解；上方输入/下方输出；红石暂停；heading_state |
| [切石机过滤海龟 — 创建机械锯过滤槽](https://github.com/xiaofuwill/CC-Utilities/blob/turtle-saw-filter/README.md) | <code>turtle-saw-filter</code> | <code>v1</code> → <code>v2</code> → <code>v3</code> | 海龟 place 到机械锯过滤槽；上方容器；heading_state；无红石暂停 |
| [拆潜影盒海龟 — 自动打开并清空潜影盒](https://github.com/xiaofuwill/CC-Utilities/blob/turtle-shulker-unbox/README.md) | <code>turtle-shulker-unbox</code> | <code>v1</code> → <code>v2</code> → <code>v3</code> | 拆潜影盒；上方供盒/前方工作位/下方收盒；unbox_state、heading_state |
| [氧化铜采集海龟 — 斑驳/锈蚀/完全氧化三阶段变体](https://github.com/xiaofuwill/CC-Utilities/blob/turtle-copper-miner/README.md) | <code>turtle-copper-miner</code> | <code>stage1-mottled</code> / <code>stage2-weathered</code> / <code>stage3-oxidized</code>（并列） | turtle.inspect 识别铜氧化阶段；上方供料/前方氧化/下方收集；红石暂停 |

### 物流与放置小工具

| 项目 | 分支 | 版本（旧 → 新） | 接口类型 |
| --- | --- | --- | --- |
| [物品收集海龟 — 上方吸物并送入前方容器](https://github.com/xiaofuwill/CC-Utilities/blob/turtle-item-collector/README.md) | <code>turtle-item-collector</code> | <code>snapshot-2026-11-06</code> | suckUp 吸取上方掉落物，drop 送入前方容器；无红石/网络 |
| [前方拾取海龟 — 拾取前方掉落物并向下传送](https://github.com/xiaofuwill/CC-Utilities/blob/turtle-front-pickup/README.md) | <code>turtle-front-pickup</code> | <code>snapshot-2026-11-17</code> | suck(64)/dropDown(64)；无红石、无移动 |
| [方块放置海龟 — 每秒在面前放置一个方块（place1.1）](https://github.com/xiaofuwill/CC-Utilities/blob/turtle-place-block/README.md) | <code>turtle-place-block</code> | <code>v1.1</code> | turtle.place 在前方放置方块；无配置/红石 |

### 监控、门禁与诊断

| 项目 | 分支 | 版本（旧 → 新） | 接口类型 |
| --- | --- | --- | --- |
| [CC 门禁 / 警报器（Player Detector for SouthCoast Hall）](https://github.com/xiaofuwill/CC-Utilities/blob/cc-gate-alarm/README.md) | <code>cc-gate-alarm</code> | <code>v3.0-source-2026-08-24</code> → <code>v3.0-revised-2026-08-24</code> → <code>v3.0-record-2026-08-25</code> → <code>v3.0-final-2026-08-25</code> → <code>v3.0-current-2026-10-07</code> | rednet 玩家侦测消息、聊天/Toast、监视器与红石；配置文件 player_config |
| [Kaleidoscope Tavern Barrel Brew Monitor — 酒桶发酵监控](https://github.com/xiaofuwill/CC-Utilities/blob/barrel-brew-monitor/README.md) | <code>barrel-brew-monitor</code> | <code>snapshot-2026-08-24</code> | blockReader brew_level/brew_time；left 红石输出；Idle/Brewing/COMPLETE |
| [Player Tracker — 口袋电脑玩家追踪器](https://github.com/xiaofuwill/CC-Utilities/blob/player-tracker/README.md) | <code>player-tracker</code> | <code>snapshot-2026-08-30</code> | Advanced Peripherals playerDetector 查询；ptrack.cfg；终端显示 |
| [inspectPackage — Create 包裹 NBT 检视器](https://github.com/xiaofuwill/CC-Utilities/blob/create-package-inspector/README.md) | <code>create-package-inspector</code> | <code>snapshot-2026-08-30</code> | 海龟/本地检视 Create 包裹 NBT；扫描相邻槽位读取 item detail |

### 远程界面与 AEGIS 工具

| 项目 | 分支 | 版本（旧 → 新） | 接口类型 |
| --- | --- | --- | --- |
| [AEGIS Schematic Remote — 监视器远程 UI](https://github.com/xiaofuwill/CC-Utilities/blob/schematic-remote-ui/README.md) | <code>schematic-remote-ui</code> | <code>v2.0.0</code> → <code>v2.2.0</code> | rednet 协议 aegis_remote；blockReader 与 Create 材料清单；schematic_config.json |
| [AEGIS Keep Remote Trigger — Keep 定时触发适配器](https://github.com/xiaofuwill/CC-Utilities/blob/aegis-keep-trigger/README.md) | <code>aegis-keep-trigger</code> | <code>v1.1</code> | rednet 协议 aegis_remote：remote_pull 发现、remote_do 触发 keep_run；仅无线 modem |
| [AEGIS 配方导出数据 factory_recipes.json](https://github.com/xiaofuwill/CC-Utilities/blob/aegis-recipe-data/README.md) | <code>aegis-recipe-data</code> | <code>snapshot-2026-09-06</code> | factory_recipes.json：recipes / alt_recipes / fluid_recipes 数据 |

### GitHub 工具

| 项目 | 分支 | 版本（旧 → 新） | 接口类型 |
| --- | --- | --- | --- |
| [CC Git Uploader — GitHub 文件上传器](https://github.com/xiaofuwill/CC-Utilities/blob/cc-git-uploader/README.md) | <code>cc-git-uploader</code> | <code>v1.0.0</code> | GitHub REST Contents API（≤1 MB）/ Git Data API（大文件）；git_upload_cfg.json |
| [GitHub Recipe Access Tester — AEGIS 配方读取测试工具](https://github.com/xiaofuwill/CC-Utilities/blob/gh-recipe-tester/README.md) | <code>gh-recipe-tester</code> | <code>v1.0.0</code> | 只读 GitHub 文件/API 测试；gh_test_config.json、gh_recipe_cache.json |

## 获取与使用

~~~bash
git clone -b smart-sorter https://github.com/xiaofuwill/CC-Utilities.git
cd CC-Utilities
~~~

- 克隆指定项目分支后，<code>versions/</code> 下是对应的版本文件；完整说明见该分支的 README.md 与 PROTOCOL.md。
- 查看标签：<code>git tag -l</code>；切换到某个版本：<code>git checkout smart-sorter-v1.2.1</code>。
- 也可以直接从 Releases 下载单个版本的压缩包；每个包内含版本说明、协议、变更记录、许可证与 <code>files/</code>。
- 全部文本以 UTF-8 保存；<code>.gitattributes</code> 使用 <code>* -text</code>，避免 Git 换行转换改写原文件字节。

## 原始文件与校验

- 桌面的 13 项输入共 115 个文件全部归档，未省略原始重复副本与 ZIP；按桌面相对路径保存在相应分支的 <code>originals/</code>。
- 每个分支的 <code>SHA256SUMS.txt</code> 覆盖 <code>originals/</code> 与 <code>versions/</code> 下所有文件，可用 <code>sha256sum -c SHA256SUMS.txt</code> 或归档校验脚本复查。
- 归档新增的文档（README/PROTOCOL/CHANGELOG/NOTICE/SOURCE-MAP 等）由归档整理生成，不是原始文件；版本文件是从原件逐字节复制或从原 ZIP 解压得到。
- 原始资料中的重复副本（如同一目录被另一个名称保存两次、同一 ZIP 同时存在）均原样保留；详见 [docs/SOURCES.md](docs/SOURCES.md) 与各分支 SOURCE-MAP.md。
- SmartSorter 桌面上只有 v1.2.1 文件，README 提到的更早版本（v1.0/v1.2）没有对应快照，本仓库不虚构。

## 验证边界与安全提示

- 本仓库是对桌面资料的归档整理，**没有在本次归档中重新运行程序或做游戏内实机验证**；各项目 README 的“已知限制”和数据说明逐项列出了提供方未验证的范围。
- 依赖 Minecraft、CC:Tweaked、Create、Advanced Peripherals、AEGIS、Kaleidoscope Tavern 等外部程序/模组的部分只通过其接口引用；这些程序与模组不在本仓库中，版本兼容性需自行确认。
- 原始文件中未发现真实 token；<code>git_upload.lua</code> 与 <code>gh_test.lua</code> 含占位 token 文案。源码/配置在运行时可能产生 <code>git_upload_cfg.json</code>、<code>player_config</code>、<code>recipes.json</code> 等含凭据或状态的文件，分支 <code>.gitignore</code> 已列出常见文件名，请勿提交这些运行时文件。
- 历史本机路径、局域网地址（如 <code>10.41.125.187:3000</code>）与测试用世界坐标保留在原始文件/说明中，仅作历史记录，不代表可用服务。

## AI 开发声明

根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。

## 许可证与致谢

本仓库按 GNU General Public License v3.0（GPL-3.0）发布，全文见 [LICENSE](LICENSE)。第三方组件、来源与 AI 声明详见 [NOTICE.md](NOTICE.md)。感谢相关模组、整合包与工具作者。
