# AEGIS Schematic Remote — 监视器远程 UI

**项目分支**：<code>schematic-remote-ui</code>　**版本（旧 → 新）**：<code>v2.0.0</code> → <code>v2.2.0</code>

**发布标签**：<code>schematic-remote-ui-v2.2.0</code>　**原始文件**：<code>originals/</code>　**协议**：[PROTOCOL.md](PROTOCOL.md)

> **AI 开发声明**：根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。

## 简介

运行在带监视器的 ComputerCraft 电脑上的 AEGIS 远程界面。通过 Advanced Peripherals 的 blockReader 读取 Create 材料清单（剪贴板/蓝图），通过 rednet（协议 <code>aegis_remote</code>）与同网络的 AEGIS 主电脑通信，执行库存查询、远端合成、全部运行与产物收集等操作。旧版为单文件 v2.0.0；新版来自 <code>schematic-craft-ui.zip</code>，新增配置文件与启动脚本，代码版本为 v2.2.0。

## 版本

| 版本 | 日期 | 定位 |
| --- | --- | --- |
| [<code>v2.0.0</code>](versions/v2.0.0/) | 2026-09-09（文件时间） | 旧版 |
| [<code>v2.2.0</code>](versions/v2.2.0/) | 2026-11-13（ZIP 成员时间） | 新版（最新） |

### 版本说明

#### v2.0.0 — 旧版

- 日期：2026-09-09（文件时间）
- 说明：桌面单文件 <code>schematic_ui.lua</code>（1,220 行）；头部与 <code>local VERSION</code> 均为 2.0.0。发现使用 rpc/rpcr 方式的 discover；支持 remote_craft、remote_pull、remote_do。
- 文件：[schematic_ui.lua](versions/v2.0.0/schematic_ui.lua)
- Git 标签：<code>schematic-remote-ui-v2.0.0</code>

#### v2.2.0 — 新版（最新）

- 日期：2026-11-13（ZIP 成员时间）
- 说明：桌面 <code>schematic-craft-ui.zip</code>，解压内容为 <code>schematic-craft-ui/startup.lua</code> 与 <code>schematic-craft-ui/schematic_craft_ui.lua</code>（1,645 行）。文件头写 v2.1.0，但代码常量 <code>local VERSION</code> 为 2.2.0；本仓库以代码常量为归档版本号，并保留这一不一致。
- 文件：[schematic_craft_ui.lua](versions/v2.2.0/schematic_craft_ui.lua)、[startup.lua](versions/v2.2.0/startup.lua)
- Git 标签：<code>schematic-remote-ui-v2.2.0</code>

## 使用说明

### 依赖（源码头部列出）
- Advanced Peripherals 的 <code>blockReader</code>（读取 Create 材料清单）。
- Create 模组的材料清单剪贴板。
- 调制解调器（有线或无线）用于 rednet。
- 监视器（至少 2 格宽、2 格高）。
- 同网络中的 AEGIS 主电脑（主电脑源码不在本仓库）。
- 可选：用于收集的箱子/木桶。

### 安装与启动
- 旧版：把 <code>schematic_ui.lua</code> 放到电脑，按源码说明运行 <code>schematic_ui</code>；无独立配置文件。
- 新版：把 <code>schematic_craft_ui.lua</code> 与 <code>startup.lua</code> 放到电脑。startup 会等待监视器就绪（最多 WAIT=10 秒），缺少 blockReader/modem 时只警告，然后前台运行 <code>shell.run("schematic_craft_ui")</code>。
- 新版配置文件为 <code>schematic_config.json</code>，读取的键包括 <code>aegisId</code>、<code>targetChest</code>、<code>autoCraft</code>、<code>autoCollect</code>、<code>skipChecked</code>、<code>readMode</code>。未提供默认文件时，界面/源码会按自身默认值或发现结果处理（具体以源码为准）。

### 操作
- 界面支持触屏（monitor_touch）与双缓冲渲染。新版具备多 AEGIS 发现与选择、容器分页、材料列表与库存分析分页、实时合成队列、失败/无配方列表、收集队列逐项进度。
- 主电脑必须与界面电脑在同一个 rednet 网络，协议名为 <code>aegis_remote</code>；AEGIS 主电脑需已开启 rednet（旧版资料提到 AEGIS 只使用无线调制解调器开启 rednet，见 <code>aegis-keep-trigger</code> 分支）。

## 协议与接口

接口、方向、配置/数据文件与消息格式见 [PROTOCOL.md](PROTOCOL.md)。

## 已知限制

- 依赖 AEGIS 主电脑，但本仓库没有 AEGIS 主电脑源码；所有 rednet 命令与回包字段来自本 UI 端的代码与注释，未在真实环境联调验证。
- 新版 ZIP 文件头写 v2.1.0、代码常量写 v2.2.0；启动脚本注释的用法仍写 <code>schematic_ui</code>，实际运行文件是 <code>schematic_craft_ui</code>。
- 未提供默认的 <code>schematic_config.json</code>，其键名来自源码读取处，具体默认值需看源码。
- 没有实机验证记录；blockReader、Create 剪贴板与所用 AEGIS 版本的接口兼容性需自行验证。
- 旧版 v2.0.0 与新版 v2.2.0 的发现方式不同（rpc/rpcr vs remote_pull/remote_snap），不要混用两端版本。

## 原始文件与来源

- 来源：桌面单文件 <code>schematic_ui.lua</code>（v2.0.0）与 <code>schematic-craft-ui.zip</code>（内含 v2.2.0 两个文件）；原始文件与 ZIP 保存在本分支 <code>originals/</code>，新版的解压副本在 <code>versions/v2.2.0/</code>。
- 源码头部注明运行要求（Advanced Peripherals blockReader、Create 材料清单、modem、monitor、同网 AEGIS 主电脑）；按作者说明本系列全部由 AI 开发。
- AEGIS 主电脑与其整合包不在本仓库。

本分支的原始文件按桌面来源路径原样保存在 <code>originals/</code>，逐文件映射见 [SOURCE-MAP.md](SOURCE-MAP.md)，校验值见 [SHA256SUMS.txt](SHA256SUMS.txt)。文件可在 [versions/](versions/) 下直接取用；归档生成的文档与说明不属于原始资料。

## 文档

- [PROTOCOL.md](PROTOCOL.md) — 协议与接口
- [CHANGELOG.md](CHANGELOG.md) — 版本记录与新旧关系
- [SOURCE-MAP.md](SOURCE-MAP.md) — 原始路径与版本文件映射
- [NOTICE.md](NOTICE.md) — 来源、AI 声明与第三方说明
- [LICENSE](LICENSE) — GNU GPL v3

## 许可证

本分支按 GNU General Public License v3.0（GPL-3.0）发布，全文见 [LICENSE](LICENSE)。根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。
