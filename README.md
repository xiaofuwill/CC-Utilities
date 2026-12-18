# 方块放置海龟 — 每秒在面前放置一个方块（place1.1）

**项目分支**：<code>turtle-place-block</code>　**版本（旧 → 新）**：<code>v1.1</code>

**发布标签**：<code>turtle-place-block-v1.1</code>　**原始文件**：<code>originals/</code>　**协议**：[PROTOCOL.md](PROTOCOL.md)

> **AI 开发声明**：根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。

## 简介

一个 20 行左右的海龟小工具：每秒查找背包中有物品的槽，尝试 <code>turtle.place()</code> 在前方放置一个方块；放置失败时打印失败信息。文件名为 <code>place1.1.lua</code>，源码内没有额外版本说明或配置。

## 版本

| 版本 | 日期 | 定位 |
| --- | --- | --- |
| [<code>v1.1</code>](versions/v1.1/) | 2026-11-04 | 唯一提供快照（文件名 1.1） |

### 版本说明

#### v1.1 — 唯一提供快照（文件名 1.1）

- 日期：2026-11-04
- 说明：来源桌面 <code>海龟项目汇总/place1.1.lua</code>，568 B；按文件名标为 v1.1，源码内部无版本号。
- 文件：[place1.1.lua](versions/v1.1/place1.1.lua)
- Git 标签：<code>turtle-place-block-v1.1</code>

## 使用说明

### 用法
- 需要普通海龟；把 <code>place1.1.lua</code> 放到海龟并运行（或自行在 startup 中调用）。
- 每秒循环：在背包中找到一个有物品的槽，调用 <code>turtle.place()</code> 把该物品放到前方；成功打印成功，失败时打印失败并继续尝试。
- 不移动、不设置朝向；不消耗燃料；无配置、无红石、无状态文件。

## 协议与接口

接口、方向、配置/数据文件与消息格式见 [PROTOCOL.md](PROTOCOL.md)。

## 已知限制

- 未在本机运行或实机测试；桌面资料没有测试脚本。
- 文件名 1.1 是唯一版本标识，源码内无版本号，也没有 1.0 快照。
- 程序无方向控制，每次只在当前前方放置；方块用尽后继续空转。

## 原始文件与来源

- 来源：桌面 <code>海龟项目汇总/place1.1.lua</code>（2026-11-04 23:03）；原始文件保存在 <code>originals/</code>。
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
