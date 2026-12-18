# 来源与原始文件

本仓库的所有原始内容来自作者桌面上的 13 项资料。下表给出每项资料归档到的项目分支；原始 115 个文件全部保留，没有删除重复副本或 ZIP。

| 桌面输入 | 原件数 | 内容 | 归档分支 |
| --- | --- | --- | --- |
| <code>仓库整理1.2.1/</code> | 15 | SmartSorter 独立版物品整理程序：README、说明书、sort.lua、startup.lua、tests（15 个文件） | <code>smart-sorter</code> |
| <code>schematic-craft-ui.zip</code> | 1 | AEGIS Schematic Remote 新版 v2.2.0（2 个 Lua 文件） | <code>schematic-remote-ui</code> |
| <code>schematic_ui.lua</code> | 1 | AEGIS Schematic Remote 旧版 v2.0.0 单文件 | <code>schematic-remote-ui</code> |
| <code>CC门禁/</code> | 3 | 门禁/警报器当前版：radia.lua、player_config.txt、startup.lua | <code>cc-gate-alarm</code> |
| <code>CC警报器（旧版）/</code> | 15 | 同一程序的源码/改版/记录改版/最终版等 15 个文件与 ZIP | <code>cc-gate-alarm</code> |
| <code>git_upload.lua</code> | 1 | CC Git Uploader v1.0.0 | <code>cc-git-uploader</code> |
| <code>inspectPackage.lua</code> | 1 | Create 包裹 NBT 检视器 | <code>create-package-inspector</code> |
| <code>gh_test.lua</code> | 1 | GitHub Recipe Access Tester v1.0.0 | <code>gh-recipe-tester</code> |
| <code>ptrack.lua</code> | 1 | Player Tracker for ComputerCraft Pocket Computers | <code>player-tracker</code> |
| <code>factory_recipes.json</code> | 1 | AEGIS 导出的配方样例数据（recipes 179、alt_recipes 3） | <code>aegis-recipe-data</code> |
| <code>keep_trigger.lua</code> | 1 | KEEP Remote Trigger v1.1 | <code>aegis-keep-trigger</code> |
| <code>酒桶监控逻辑/</code> | 1 | Kaleidoscope Tavern 酒桶发酵监控 startup.lua | <code>barrel-brew-monitor</code> |
| <code>海龟项目汇总/</code> | 73 | 73 个文件：自动合成、分解、切石机过滤、拆潜影盒、氧化铜、收集、拾取、放置等海龟程序与 ZIP | <code>turtle-*（11 个分支）</code> |

合计：<code>115</code> 个原始文件（输入目录共 115 个文件，每个都被某个分支的 originals 列表覆盖；无遗漏、无额外文件）。

## 海龟项目拆分

桌面 <code>海龟项目汇总/</code> 的 73 个文件、44 个目录被拆成 11 个分支；拆分只影响展示与版本归类，所有原始路径（包括同一程序的多份重复副本和 ZIP）都原样保留在对应分支的 <code>originals/</code>。

| 分支 | 内容 | 版本 |
| --- | --- | --- |
| <code>turtle-autocraft-barrel</code> | CC 海龟自动合成：顶部木桶中心 9 格学配方，前方取料，向下输出，红石暂停（v1 / v2） | <code>v1</code>、<code>v2</code> |
| <code>turtle-autocraft-controller</code> | 通过有线网络外设控制 Crafty Turtle 自动合成的主控程序（学习单配方、批量 64、红石停机） | <code>snapshot-2026-08-10</code> |
| <code>turtle-autocraft-learn</code> | 自动合成海龟自学系列：V1 木桶学习、V3 E 键 3×3 自学、V3.1 右侧唤醒、V3.1 顶部输入版 | <code>v1</code>、<code>v3</code>、<code>v3.1</code>、<code>v3.1-up-into-bottom</code> |
| <code>turtle-autocraft-dual-source</code> | CC 自动合成海龟：前方与上方两个取料容器，按材料来源标记自动换源，E 键自学与批量合成 | <code>v1</code>、<code>v2</code> |
| <code>turtle-decompose</code> | CC 海龟自动分解：从上方取一组物品反复 turtle.craft，产物向下、剩余原物品保留，带红石暂停与朝向恢复 | <code>v1</code>、<code>v2</code> |
| <code>turtle-saw-filter</code> | CC 海龟为 Create 机械锯过滤槽逐个送入恰好 1 个物品，其余退回上方容器；三版修复与朝向增强 | <code>v1</code>、<code>v2</code>、<code>v3</code> |
| <code>turtle-shulker-unbox</code> | CC 海龟拆潜影盒：上方供盒、前方工作位、下方收空盒；三版逐步增加朝向恢复与开放侧检测 | <code>v1</code>、<code>v2</code>、<code>v3</code> |
| <code>turtle-copper-miner</code> | CC 海龟自动采集氧化铜：按阶段识别、上方供铜块、前方氧化、下方收集；三份变体分别为斑驳/锈蚀/完全氧化阈值 | <code>stage1-mottled</code>、<code>stage2-weathered</code>、<code>stage3-oxidized</code> |
| <code>turtle-item-collector</code> | CC 海龟持续 suckUp 收集上方掉落物并全部 drop 到前方容器（附重复的“上方吸物海龟”副本） | <code>snapshot-2026-11-06</code> |
| <code>turtle-front-pickup</code> | CC 海龟循环 turtle.suck(64) 拾取前方掉落物并用 dropDown(64) 送入下方容器 | <code>snapshot-2026-11-17</code> |
| <code>turtle-place-block</code> | CC 海龟 20 行小工具：每秒从背包找物品并用 turtle.place() 放到前方；文件名标 1.1 | <code>v1.1</code> |

## 版本与原件的区别

- <code>originals/</code>：桌面原件逐字节复制，路径以桌面相对路径（如 <code>originals/海龟项目汇总/...</code>）保留；包括原始 ZIP、README、测试脚本、示例配置，以及重复副本。
- <code>versions/&lt;版本&gt;/</code>：从原件复制或解压得到的可直接使用文件；多数项目只放该版本的核心程序与启动脚本。对于只有单个文件的工具，版本目录即该文件。
- <code>schematic-remote-ui</code> 的 v2.2.0 来自 <code>schematic-craft-ui.zip</code>；ZIP 原件在 originals/，解压的两个 Lua 文件在 versions/v2.2.0/。其它项目没有从 ZIP 解压到 versions/，其 ZIP 仅作为原件保留（原件中可能包含同一版本的另一份文件树）。
- 归档新增的 README/PROTOCOL/CHANGELOG/NOTICE/SOURCE-MAP/SHA256SUMS 等文件不属于原始资料；每个分支的 SHA256SUMS 覆盖 originals/ 与 versions/。

## 版本命名与未提供内容

- SmartSorter 桌面仅提供 v1.2.1；README 提到的 v1.0、v1.2 中间历史不在资料中，本仓库未虚构。
- CC 门禁/警报器源码头部全部写 Version 3.0；五个标签（<code>v3.0-source-2026-08-24</code> 等）是依据目录、时间和内容差异的归档命名，不代表源码内有五个版本号。当前版相对最终版仅三处差异（range 默认、Toast 文案、监视器标题），详见该分支 CHANGELOG。
- 新 schematic-remote-ui ZIP 文件头写 v2.1.0，代码常量写 v2.2.0；归档使用 v2.2.0 并注明不一致。
- 部分文件无版本号（例如海龟主控电脑、ptrack、检查器等），标签采用 <code>snapshot-YYYY-MM-DD</code>（日期取自桌面文件时间，配方数据取自导出时间）；详见各分支 README。

## 来源、AI 与依赖

- 根据作者说明，所有项目由 AI 开发（部分源码头部可见 “created by Trae AI”）；整理者只做了归档、结构划分、版本标注与文档整理。
- SmartSorter 自述从 A.E.G.I.S. 整合包 <code>computer/20_storage/20_0_inventory.lua</code> 的 <code>optStore</code> 逻辑抽取重写；AEGIS 整合包/主电脑源码不在本仓库。
- AEGIS 相关工具、Create/CC:Tweaked/Advanced Peripherals/Kaleidoscope Tavern 等仅通过接口或名称引用；本仓库不包含这些模组的源码或二进制。

## 安全提示

原始资料经全量检索只发现占位 token（<code>ghp_xxxxxxxxxx</code>、<code>github_pat_</code> 等），没有真实可用凭据；历史本机路径、局域网地址与测试坐标被原样保留。运行时生成的 <code>git_upload_cfg.json</code> 等文件可能含真实凭据，已被各分支 .gitignore 忽略，请勿提交。
