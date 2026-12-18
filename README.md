# 前方拾取海龟 — 拾取前方掉落物并向下传送

**项目分支**：<code>turtle-front-pickup</code>　**版本（旧 → 新）**：<code>snapshot-2026-11-17</code>

**发布标签**：<code>turtle-front-pickup-snapshot-2026-11-17</code>　**原始文件**：<code>originals/</code>　**协议**：[PROTOCOL.md](PROTOCOL.md)

> **AI 开发声明**：根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。

## 简介

极简的前方拾取程序：循环用 <code>turtle.suck(64)</code> 拾取前方掉落物，再把背包物品 <code>dropDown(64)</code> 送入下方容器。无移动、无燃料消耗、无红石暂停、无配方；启动脚本退出后每 3 秒重新拉起。

## 版本

| 版本 | 日期 | 定位 |
| --- | --- | --- |
| [<code>snapshot-2026-11-17</code>](versions/snapshot-2026-11-17/) | 2026-11-17 | 唯一提供快照 |

### 版本说明

#### snapshot-2026-11-17 — 唯一提供快照

- 日期：2026-11-17
- 说明：来源 <code>前方拾取海龟/front-pickup/{pickup.lua,startup.lua}</code> 与 <code>前方拾取海龟.zip</code>；pickup.lua 文件时间为 2026-11-16，startup.lua 与 ZIP 为 2026-11-17，归档按 ZIP 日期命名。
- 文件：[pickup.lua](versions/snapshot-2026-11-17/pickup.lua)、[startup.lua](versions/snapshot-2026-11-17/startup.lua)
- Git 标签：<code>turtle-front-pickup-snapshot-2026-11-17</code>

## 使用说明

### 布局
~~~text
            [ 海龟 ]
      [ 前方：掉落物 ]  ← turtle.suck(64)
      [ 下方容器 ]      ← turtle.dropDown(64)
~~~
- 文件：<code>pickup.lua</code> + <code>startup.lua</code>。
- 启动后循环：前方吸取（每轮最多 64 个）→ 将背包全部向下丢（每次最多 64 个）→ 空闲时等待 0.5 秒；背包满/下方容器不可用时等待 10 秒重试。
- 启动脚本执行 <code>pickup.lua</code>，结束后等待 3 秒重新运行（便于异常后恢复）。

## 协议与接口

接口、方向、配置/数据文件与消息格式见 [PROTOCOL.md](PROTOCOL.md)。

## 已知限制

- 未在本机运行或实机测试；桌面资料无测试脚本。
- 依赖前方掉落物与下方容器；不会主动移动或开盒。
- 每次最多处理 64 个物品；大量物品/容器频繁满时会反复等待。
- 版本命名采用 ZIP 日期 2026-11-17；程序源码本身没有版本号。

## 原始文件与来源

- 来源：桌面 <code>海龟项目汇总/前方拾取海龟/</code> 与 <code>前方拾取海龟.zip</code>；原始文件保存在 <code>originals/</code>。
- 按作者说明本程序由 AI 开发；CC:Tweaked 为外部模组。

本分支的原始文件按桌面来源路径原样保存在 <code>originals/</code>，逐文件映射见 [SOURCE-MAP.md](SOURCE-MAP.md)，校验值见 [SHA256SUMS.txt](SHA256SUMS.txt)。文件可在 [versions/](versions/) 下直接取用；归档生成的文档与说明不属于原始资料。

## 文档

- [PROTOCOL.md](PROTOCOL.md) — 协议与接口
- [CHANGELOG.md](CHANGELOG.md) — 版本记录与新旧关系
- [SOURCE-MAP.md](SOURCE-MAP.md) — 原始路径与版本文件映射
- [NOTICE.md](NOTICE.md) — 来源、AI 声明与第三方说明
- [LICENSE](LICENSE) — GNU GPL v3

## 许可证

本分支按 GNU General Public License v3.0（GPL-3.0）发布，全文见 [LICENSE](LICENSE)。根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。
