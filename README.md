# Kaleidoscope Tavern Barrel Brew Monitor — 酒桶发酵监控

**项目分支**：<code>barrel-brew-monitor</code>　**版本（旧 → 新）**：<code>snapshot-2026-08-24</code>

**发布标签**：<code>barrel-brew-monitor-snapshot-2026-08-24</code>　**原始文件**：<code>originals/</code>　**协议**：[PROTOCOL.md](PROTOCOL.md)

> **AI 开发声明**：根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。

## 简介

安装在 CC 电脑 <code>startup.lua</code> 中的酒桶酿造监控逻辑：通过 <code>blockReader</code> 外设周期读取方块数据字段 <code>brew_level</code> 与 <code>brew_time</code>，在左侧红石输出表示完成状态。源码未声明版本号，文件头名称为 “Kaleidoscope Tavern Barrel Brew Monitor”。

## 版本

| 版本 | 日期 | 定位 |
| --- | --- | --- |
| [<code>snapshot-2026-08-24</code>](versions/snapshot-2026-08-24/) | 2026-08-24（文件时间） | 最新（唯一提供快照） |

### 版本说明

#### snapshot-2026-08-24 — 最新（唯一提供快照）

- 日期：2026-08-24（文件时间）
- 说明：单文件 <code>startup.lua</code>（57 行，1,628 B）；无版本号，以文件日期作为归档快照标识。
- 文件：[startup.lua](versions/snapshot-2026-08-24/startup.lua)
- Git 标签：<code>barrel-brew-monitor-snapshot-2026-08-24</code>

## 使用说明

### 安装
- 把本文件放到 CC 电脑的启动目录，命名为 <code>startup.lua</code>（原文件即 startup.lua，开机直接运行）。
- 电脑旁接 Advanced Peripherals 的 <code>blockReader</code>，对准酒桶方块。
- 红石输出接在电脑左侧（<code>left</code>）。完成（<code>brew_level == 6</code>）时输出红石信号；空闲/酿造中/无数据时关闭并休眠。

### 状态行为
- 每 0.5 秒轮询一次 <code>getBlockData()</code>。
- 无数据、<code>brew_level==0</code>（Idle）或 <code>0&lt;brew_level&lt;6</code>（Brewing）：红石输出关闭，休眠 10 秒。
- <code>brew_level==6</code>（COMPLETE）：红石输出开启，每 1 秒复查。
- 不写入任何文件，不发送 rednet 消息。

## 协议与接口

接口、方向、配置/数据文件与消息格式见 [PROTOCOL.md](PROTOCOL.md)。

## 已知限制

- 无版本号；<code>snapshot-2026-08-24</code> 是归档标识。
- 依赖提供 <code>blockReader</code> 外设的模组及 Kaleidoscope Tavern 酒桶的方块数据字段；字段值/状态含义在不同模组版本中可能不同，未实机验证。
- 红石输出固定为 left，不能配置；监控只区分 brew_level 0、1–5、6 与读取异常，不解析更细状态。

## 原始文件与来源

- 来源：桌面目录 <code>酒桶监控逻辑/startup.lua</code>（1,628 B，2026-08-24），文件头为 “Kaleidoscope Tavern Barrel Brew Monitor”；完整保存在本分支 <code>originals/酒桶监控逻辑/startup.lua</code>。
- 依赖 Kaleidoscope Tavern 与 Advanced Peripherals 的 blockReader 外设；相关模组不在本仓库。按作者说明本程序由 AI 开发。

本分支的原始文件按桌面来源路径原样保存在 <code>originals/</code>，逐文件映射见 [SOURCE-MAP.md](SOURCE-MAP.md)，校验值见 [SHA256SUMS.txt](SHA256SUMS.txt)。文件可在 [versions/](versions/) 下直接取用；归档生成的文档与说明不属于原始资料。

## 文档

- [PROTOCOL.md](PROTOCOL.md) — 协议与接口
- [CHANGELOG.md](CHANGELOG.md) — 版本记录与新旧关系
- [SOURCE-MAP.md](SOURCE-MAP.md) — 原始路径与版本文件映射
- [NOTICE.md](NOTICE.md) — 来源、AI 声明与第三方说明
- [LICENSE](LICENSE) — GNU GPL v3

## 许可证

本分支按 GNU General Public License v3.0（GPL-3.0）发布，全文见 [LICENSE](LICENSE)。根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。
