# Player Tracker — 口袋电脑玩家追踪器

**项目分支**：<code>player-tracker</code>　**版本（旧 → 新）**：<code>snapshot-2026-08-30</code>

**发布标签**：<code>player-tracker-snapshot-2026-08-30</code>　**原始文件**：<code>originals/</code>　**协议**：[PROTOCOL.md](PROTOCOL.md)

> **AI 开发声明**：根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。

## 简介

面向 ComputerCraft 口袋电脑的玩家追踪程序：通过 Advanced Peripherals 的 <code>playerDetector</code> 外设搜索玩家、显示坐标并提供雷达/指南针式的方向提示。配置文件 <code>/ptrack.cfg</code> 是纯文本玩家名，作为箭头参照的“我”。源码未声明版本号。

## 版本

| 版本 | 日期 | 定位 |
| --- | --- | --- |
| [<code>snapshot-2026-08-30</code>](versions/snapshot-2026-08-30/) | 2026-08-30（文件时间） | 最新（唯一提供快照） |

### 版本说明

#### snapshot-2026-08-30 — 最新（唯一提供快照）

- 日期：2026-08-30（文件时间）
- 说明：源码未声明版本号；按约定以文件日期作为快照标识。528 行，18,366 B。
- 文件：[ptrack.lua](versions/snapshot-2026-08-30/ptrack.lua)
- Git 标签：<code>player-tracker-snapshot-2026-08-30</code>

## 使用说明

### 安装
- 把 <code>ptrack.lua</code> 复制为程序 <code>ptrack</code>，运行 <code>ptrack</code>。
- 在电脑根目录创建纯文本文件 <code>/ptrack.cfg</code>，内容为一个玩家名（用于箭头参照“我”的位置）。未配置时会使用默认值或提示，具体以源码为准。
- 需要 <code>playerDetector</code> 外设（Advanced Peripherals）。
- 跨维度追踪需要在 Advanced Peripherals 配置中设置 <code>playerDetMultiDimensional=true</code>、<code>playerDetMaxRange=-1</code>。

### 行为
- 每 <code>REFRESH=1.0</code> 秒刷新一次；显示玩家列表、坐标与相对参照玩家的方向/距离（雷达/指南针样式，具体排版以源码为准）。
- 只读玩家信息，不修改世界或玩家数据。

## 协议与接口

接口、方向、配置/数据文件与消息格式见 [PROTOCOL.md](PROTOCOL.md)。

## 已知限制

- 源码无版本号；<code>snapshot-2026-08-30</code> 是归档快照标识，不是作者声明的版本。
- 未提供实机测试记录；跨维度/大范围依赖 Advanced Peripherals 配置，超出范围或不同维度时可能不返回目标。
- 只显示 AP 能读取到的在线玩家，不能追踪离线玩家。

## 原始文件与来源

- 来源：桌面单文件 <code>ptrack.lua</code>（18,366 B，2026-08-30），头部标题为 “Player Tracker for ComputerCraft Pocket Computers”；完整保存在本分支 <code>originals/ptrack.lua</code>。
- 按作者说明本程序由 AI 开发。依赖 Advanced Peripherals 的 playerDetector，该模组不在本仓库。

本分支的原始文件按桌面来源路径原样保存在 <code>originals/</code>，逐文件映射见 [SOURCE-MAP.md](SOURCE-MAP.md)，校验值见 [SHA256SUMS.txt](SHA256SUMS.txt)。文件可在 [versions/](versions/) 下直接取用；归档生成的文档与说明不属于原始资料。

## 文档

- [PROTOCOL.md](PROTOCOL.md) — 协议与接口
- [CHANGELOG.md](CHANGELOG.md) — 版本记录与新旧关系
- [SOURCE-MAP.md](SOURCE-MAP.md) — 原始路径与版本文件映射
- [NOTICE.md](NOTICE.md) — 来源、AI 声明与第三方说明
- [LICENSE](LICENSE) — GNU GPL v3

## 许可证

本分支按 GNU General Public License v3.0（GPL-3.0）发布，全文见 [LICENSE](LICENSE)。根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。
