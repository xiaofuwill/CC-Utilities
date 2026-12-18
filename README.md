# 自动合成主控电脑 — Advanced Computer 控制端

**项目分支**：<code>turtle-autocraft-controller</code>　**版本（旧 → 新）**：<code>snapshot-2026-08-10</code>

**发布标签**：<code>turtle-autocraft-controller-snapshot-2026-08-10</code>　**原始文件**：<code>originals/</code>　**协议**：[PROTOCOL.md](PROTOCOL.md)

> **AI 开发声明**：根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。

## 简介

运行在 CC:Tweaked Advanced Computer 上的主控程序：通过有线网络连接海龟、上方木桶与下方容器，从木桶中间 9 格学习一个配方，之后从下方容器取料、推入海龟合成网格、读取产物并回收到下方容器。只保存一个配方（新的覆盖旧的），每轮最多 64 批，支持红石停机和崩溃重启。

## 版本

| 版本 | 日期 | 定位 |
| --- | --- | --- |
| [<code>snapshot-2026-08-10</code>](versions/snapshot-2026-08-10/) | 2026-08-10（文件时间） | 最新（唯一提供快照） |

### 版本说明

#### snapshot-2026-08-10 — 最新（唯一提供快照）

- 日期：2026-08-10（文件时间）
- 说明：来源 <code>auto_craft/电脑/startup.lua</code>（14,513 B，489 行）；源码未声明版本号，以文件时间作为快照标识。
- 文件：[startup.lua](versions/snapshot-2026-08-10/startup.lua)
- Git 标签：<code>turtle-autocraft-controller-snapshot-2026-08-10</code>

## 使用说明

### 布局与依赖
~~~text
    [ 木桶（海龟上方）]   ← 中间 9 格放材料用于学习配方
    [ Crafty Turtle ]     ← 通过有线网络接入主控电脑
    [ 容器（海龟下方）]   ← 放原料并接收产物
    [ Advanced Computer ] ← 运行本程序，通过有线网络连接以上设备
~~~
- **主控程序本身不调用 turtle.craft**：它把材料推入海龟的 3×3 网格，轮询非网格槽等待产物出现。因此还需要海龟端能完成合成（源码头部要求 Crafty Turtle，注释说“只负责 craft()”）；海龟端配套程序未随桌面资料提供，未验证完整链路。
- 安装：把文件作为电脑的 <code>startup.lua</code>（启动目录）运行。程序会自动探测外设并写 <code>autocraft_config.json</code>；学习完成后写 <code>recipe.json</code>。
- 红石：任意面有信号时停机（等当前合成完成后），信号消失恢复；材料足时 1 秒/轮，不足 10 秒/轮；崩溃自动重启。

## 协议与接口

接口、方向、配置/数据文件与消息格式见 [PROTOCOL.md](PROTOCOL.md)。

## 已知限制

- 源码没有调用任何 <code>turtle.craft</code> 的代码；需要 Crafty Turtle 自动合成或缺失的海龟端程序。桌面资料只有主控脚本，完整自动合成链路未被归档验证。
- 无版本号；<code>snapshot-2026-08-10</code> 仅为归档标识。
- 只保存一个配方；批量上限固定 64，红石停机/轮询行为见源码。
- 未在本机运行（本机无 Lua），也无实机测试记录随资料提供。

## 原始文件与来源

- 来源：桌面 <code>海龟项目汇总/auto_craft/电脑/startup.lua</code>（2026-08-10），完整保存在本分支 <code>originals/海龟项目汇总/auto_craft/电脑/startup.lua</code>。
- 按作者说明本程序由 AI 开发；主控头部说明它通过网络控制 Crafty Turtle。Crafty Turtle、CC:Tweaked 为外部模组。

本分支的原始文件按桌面来源路径原样保存在 <code>originals/</code>，逐文件映射见 [SOURCE-MAP.md](SOURCE-MAP.md)，校验值见 [SHA256SUMS.txt](SHA256SUMS.txt)。文件可在 [versions/](versions/) 下直接取用；归档生成的文档与说明不属于原始资料。

## 文档

- [PROTOCOL.md](PROTOCOL.md) — 协议与接口
- [CHANGELOG.md](CHANGELOG.md) — 版本记录与新旧关系
- [SOURCE-MAP.md](SOURCE-MAP.md) — 原始路径与版本文件映射
- [NOTICE.md](NOTICE.md) — 来源、AI 声明与第三方说明
- [LICENSE](LICENSE) — GNU GPL v3

## 许可证

本分支按 GNU General Public License v3.0（GPL-3.0）发布，全文见 [LICENSE](LICENSE)。根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。
