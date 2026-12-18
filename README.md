# 物品收集海龟 — 上方吸物并送入前方容器

**项目分支**：<code>turtle-item-collector</code>　**版本（旧 → 新）**：<code>snapshot-2026-11-06</code>

**发布标签**：<code>turtle-item-collector-snapshot-2026-11-06</code>　**原始文件**：<code>originals/</code>　**协议**：[PROTOCOL.md](PROTOCOL.md)

> **AI 开发声明**：根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。

## 简介

一个只做物品收集的小海龟程序：循环用 <code>turtle.suckUp()</code> 吸取上方的掉落物，再把背包里的物品全部<code>turtle.drop()</code> 到前方容器。无红石、无移动、无配方；桌面同时保留了“上方吸物海龟”同内容副本。

## 版本

| 版本 | 日期 | 定位 |
| --- | --- | --- |
| [<code>snapshot-2026-11-06</code>](versions/snapshot-2026-11-06/) | 2026-11-06 | 唯一提供快照 |

### 版本说明

#### snapshot-2026-11-06 — 唯一提供快照

- 日期：2026-11-06
- 说明：来源 <code>item-collector/item-collector/{collector.lua,startup.lua}</code>、<code>item-collector.zip</code>，以及桌面重复副本 <code>上方吸物海龟/item-collector/</code> 与 <code>上方吸物海龟.zip</code>（源码同样为 2026-11-06）。
- 文件：[collector.lua](versions/snapshot-2026-11-06/collector.lua)、[startup.lua](versions/snapshot-2026-11-06/startup.lua)
- Git 标签：<code>turtle-item-collector-snapshot-2026-11-06</code>

## 使用说明

### 布局
~~~text
      [ 上方：掉落物位置 ]  ← 海龟用 suckUp 吸取
            [ 海龟 ]
      [ 前方容器 ]          ← 用 drop 全部送出
~~~
- 文件：<code>collector.lua</code> + <code>startup.lua</code>（开机运行 collector）。
- 前方必须可被识别为容器（源码用 <code>peripheral.wrap("front")</code> 读取）；若前方不是容器，按源码等待/重试。
- 启动后一直循环：吸上方 → 全部丢前方。没有红石暂停、不会自动移动或唤醒邻居。

## 协议与接口

接口、方向、配置/数据文件与消息格式见 [PROTOCOL.md](PROTOCOL.md)。

## 已知限制

- 未在本机运行或实机测试；桌面资料没有测试脚本。
- 依赖海龟上方有掉落物/前方有容器；不会移动、不会清空容器、不会处理燃料。
- 桌面以两个名字保存了同一程序；“上方吸物海龟”为重复副本，不另立版本。

## 原始文件与来源

- 来源：桌面 <code>海龟项目汇总/item-collector/</code>、<code>上方吸物海龟/</code> 及 ZIP；全部原始文件保存在 <code>originals/</code>。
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
