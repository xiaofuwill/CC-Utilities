# 自动分解海龟 — 反复合成分解物品

**项目分支**：<code>turtle-decompose</code>　**版本（旧 → 新）**：<code>v1</code> → <code>v2</code>

**发布标签**：<code>turtle-decompose-v2</code>　**原始文件**：<code>originals/</code>　**协议**：[PROTOCOL.md](PROTOCOL.md)

> **AI 开发声明**：根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。

## 简介

运行在 Crafty Turtle 上的自动分解程序：从上方容器取一组物品到槽 1，反复调用 <code>turtle.craft</code> 把物品分解（例如工作台合成配方只有一个材料、产物不同），非原物品丢到下方、剩余原物品保留。不需要配方文件或批量限额；支持红石暂停。旧版 306 行，新版 415 行。

## 版本

| 版本 | 日期 | 定位 |
| --- | --- | --- |
| [<code>v1</code>](versions/v1/) | 2026-11-07 | 旧版（目录名“分解海龟V3”，306 行） |
| [<code>v2</code>](versions/v2/) | 2026-11-07 | 新版（415 行） |

### 版本说明

#### v1 — 旧版（目录名“分解海龟V3”，306 行）

- 日期：2026-11-07
- 说明：来源 <code>旧版海龟/分解海龟V3/auto-decompose/</code> 与 <code>旧版海龟/分解海龟V3.zip</code>。开机与每 30 秒整圈转向唤醒邻居。
- 文件：[autocraft.lua](versions/v1/autocraft.lua)、[startup.lua](versions/v1/startup.lua)
- Git 标签：<code>turtle-decompose-v1</code>

#### v2 — 新版（415 行）

- 日期：2026-11-07
- 说明：来源 <code>分解海龟/auto-decompose/</code> 与 <code>分解海龟.zip</code>。开机与每 30 秒只向右转一步再转回，并用四侧地标恢复朝向（<code>heading_state</code>）。
- 文件：[autocraft.lua](versions/v2/autocraft.lua)、[startup.lua](versions/v2/startup.lua)
- Git 标签：<code>turtle-decompose-v2</code>

## 使用说明

### 布局与运行
~~~text
      [ 上方容器 ]  ← 放入要分解的物品
            [ 海龟 ]
      [ 下方容器 ]  ← 分解产物输出
~~~
- 需要 Crafty Turtle（使用 <code>turtle.craft</code>）。
- 启动后从上方容器取一组物品到槽 1，反复执行 <code>turtle.craft(CRAFT_CHUNK)</code>；每次把新产生的非原物品丢到下方，原物品（尚未分解完的部分）保留在背包继续处理。
- 每轮最多循环 <code>MAX_PASSES=16</code> 次；背包满或无法继续时保留输入并重试；不需要配方文件，也不需要设定批量上限。
- 任意面红石信号会暂停，当前一轮/当前合成结束后等待信号消失再继续。
- v1 的开机/定时唤醒会让海龟整圈转向；v2 改成只向右一步再回来，并依赖四侧地标方块恢复朝向。

## 协议与接口

接口、方向、配置/数据文件与消息格式见 [PROTOCOL.md](PROTOCOL.md)。

## 已知限制

- 未在本机运行或实机测试，桌面资料无该程序测试脚本。
- 头部与实现关于 <code>turtle.craft</code> 的数量不一致（注释 16，实现 64）；本文档以代码为准。
- 依赖 Crafty Turtle 与可分解的配方；其它物品/配方可能无法分解或导致空转。
- 新版朝向恢复依赖四侧可识别地标（源码定义的锚点方块）；不保证任意环境。
- 旧版与新版都没有已验证的自动化测试或真机记录。

## 原始文件与来源

- 来源：桌面 <code>海龟项目汇总/旧版海龟/分解海龟V3/</code>、<code>分解海龟/</code> 与对应 ZIP；完整原始文件保存在 <code>originals/</code>。
- 按作者说明本程序由 AI 开发；Crafty Turtle、CC:Tweaked 为外部模组。

本分支的原始文件按桌面来源路径原样保存在 <code>originals/</code>，逐文件映射见 [SOURCE-MAP.md](SOURCE-MAP.md)，校验值见 [SHA256SUMS.txt](SHA256SUMS.txt)。文件可在 [versions/](versions/) 下直接取用；归档生成的文档与说明不属于原始资料。

## 文档

- [PROTOCOL.md](PROTOCOL.md) — 协议与接口
- [CHANGELOG.md](CHANGELOG.md) — 版本记录与新旧关系
- [SOURCE-MAP.md](SOURCE-MAP.md) — 原始路径与版本文件映射
- [NOTICE.md](NOTICE.md) — 来源、AI 声明与第三方说明
- [LICENSE](LICENSE) — GNU GPL v3

## 许可证

本分支按 GNU General Public License v3.0（GPL-3.0）发布，全文见 [LICENSE](LICENSE)。根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。
