# 拆潜影盒海龟 — 自动打开并清空潜影盒

**项目分支**：<code>turtle-shulker-unbox</code>　**版本（旧 → 新）**：<code>v1</code> → <code>v2</code> → <code>v3</code>

**发布标签**：<code>turtle-shulker-unbox-v3</code>　**原始文件**：<code>originals/</code>　**协议**：[PROTOCOL.md](PROTOCOL.md)

> **AI 开发声明**：根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。

## 简介

自动拆潜影盒：上方容器供应潜影盒，海龟在前方工作位放置/检查潜影盒；检测到空盒后 dig、捡起并把空盒丢到下方容器；非空盒等待 15 秒后再试；上方无盒或前方无盒时等待。三版分别为 600 行（旧版）、708 行（增加单步唤醒与朝向恢复）、788 行（改用开放侧规则与侧签名）。

## 版本

| 版本 | 日期 | 定位 |
| --- | --- | --- |
| [<code>v1</code>](versions/v1/) | 2026-11-06 11:02 | 旧版（600 行） |
| [<code>v2</code>](versions/v2/) | 2026-11-07 22:01 | 第二版（708 行） |
| [<code>v3</code>](versions/v3/) | 2026-11-07 23:34 | 最新版（788 行） |

### 版本说明

#### v1 — 旧版（600 行）

- 日期：2026-11-06 11:02
- 说明：来源 <code>旧版海龟/shulker-unbox/shulker-unbox/</code> 与 ZIP。源码注释提示 <code>turtle.inspect</code> 仅返回 name/state/tags。
- 文件：[unbox.lua](versions/v1/unbox.lua)、[startup.lua](versions/v1/startup.lua)
- Git 标签：<code>turtle-shulker-unbox-v1</code>

#### v2 — 第二版（708 行）

- 日期：2026-11-07 22:01
- 说明：来源 <code>旧版海龟/拆盒海龟/shulker-unbox/</code> 与 <code>旧版海龟/拆盒海龟.zip</code>。增加单姿态唤醒与地标朝向恢复。
- 文件：[unbox.lua](versions/v2/unbox.lua)、[startup.lua](versions/v2/startup.lua)
- Git 标签：<code>turtle-shulker-unbox-v2</code>

#### v3 — 最新版（788 行）

- 日期：2026-11-07 23:34
- 说明：来源 <code>拆潜影盒海龟/shulker-unbox/</code> 与 <code>拆潜影盒海龟.zip</code>。改用开放侧规则与侧签名：front 是唯一空气/潜影盒侧时直接面向；否则取非前三侧签名，邻接 turtle 归一为 turtle，front 不参与。
- 文件：[unbox.lua](versions/v3/unbox.lua)、[startup.lua](versions/v3/startup.lua)
- Git 标签：<code>turtle-shulker-unbox-v3</code>

## 使用说明

### 布局与流程
~~~text
      [ 上方容器 ]  ← 潜影盒来源
            [ 海龟 ]
      [ 下方容器 ]  ← 空盒输出
      [ 前方工作位 ] ← 放置/拆开潜影盒
~~~
- 从上方容器取一个潜影盒放到前方工作位。
- 若前方有潜影盒，先检查内容：
  - 空盒：<code>turtle.dig</code> 拆掉，捡起空盒，再丢到下方容器（空盒必须先离开前方工作位）。
  - 非空盒：等待 15 秒后重试，直到空。
- 若前方没有潜影盒：从上方取一个（若上方为空则等待 15 秒）；背包里若还有空盒会优先向下推。
- 工作位周围需留有让海龟拆盒/放置的空间；不要在手前放实心方块。
- 需要能使用 <code>turtle.inspect</code> / <code>turtle.place</code> / <code>turtle.dig</code> 的普通海龟（拆盒不要求 Crafty Turtle，但以源码调用的 API 为准）。
- v2 起开机/每 30 秒会单步转向唤醒邻居并用地标恢复朝向；v3 按“开放侧”规则决定面向，状态文件为 <code>unbox_state</code> 与 <code>heading_state</code>。

## 协议与接口

接口、方向、配置/数据文件与消息格式见 [PROTOCOL.md](PROTOCOL.md)。

## 已知限制

- 未在本机运行或实机测试；桌面资料没有测试脚本。
- 依赖潜影盒在 CC 中的交互语义；不同版本 CC:Tweaked/模组可能改变 <code>turtle.inspect</code> 或容器接口。
- 非空盒只按 15 秒等待轮询，不主动搬出盒内物品。
- v2/v3 的朝向恢复依赖地标方块与周围结构；变更环境可能导致面向失败。
- 旧版 v1 没有朝向恢复与侧签名；不做货物搬运进出箱的额外处理。

## 原始文件与来源

- 来源：桌面 <code>海龟项目汇总/旧版海龟/shulker-unbox/</code>、<code>旧版海龟/拆盒海龟/</code>、<code>拆潜影盒海龟/</code> 及 ZIP；全部原始文件保存在 <code>originals/</code>。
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
