# 氧化铜采集海龟 — 斑驳/锈蚀/完全氧化三阶段变体

**项目分支**：<code>turtle-copper-miner</code>　**版本（旧 → 新）**：<code>stage1-mottled</code> → <code>stage2-weathered</code> → <code>stage3-oxidized</code>

**发布标签**：<code>turtle-copper-miner-variants</code>　**原始文件**：<code>originals/</code>　**协议**：[PROTOCOL.md](PROTOCOL.md)

> **AI 开发声明**：根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。

## 简介

通过让铜块在前方自然氧化，再按氧化阶段采集的零燃料海龟程序。三份文件都 326 行、9,367 B，仅 <code>STAGE</code> 常量、文件名与 startup 不同：斑驳版采集斑驳及之后阶段，锈蚀版采集锈蚀及之后，完全氧化版仅采集完全氧化。时间相同（2026-11-09），属于并列变体而不是先后版本。支持任意面红石暂停、上方补料、下方收集。

## 版本

本分支三个版本是并列变体（按采集阶段区分），不是先后迭代。

| 版本 | 日期 | 定位 |
| --- | --- | --- |
| [<code>stage1-mottled</code>](versions/stage1-mottled/) | 2026-11-09 14:37 | 阶段 1 变体（斑驳及之后） |
| [<code>stage2-weathered</code>](versions/stage2-weathered/) | 2026-11-09 14:37 | 阶段 2 变体（锈蚀及之后） |
| [<code>stage3-oxidized</code>](versions/stage3-oxidized/) | 2026-11-09 14:37 | 阶段 3 变体（仅完全氧化） |

### 版本说明

#### stage1-mottled — 阶段 1 变体（斑驳及之后）

- 日期：2026-11-09 14:37
- 说明：来源 <code>氧化铜海龟/copper-miner/斑驳/{copper_exposed.lua,startup.lua}</code>；<code>氧化铜海龟.zip</code> 作为三变体归档包记录在此。
- 文件：[copper_exposed.lua](versions/stage1-mottled/copper_exposed.lua)、[startup.lua](versions/stage1-mottled/startup.lua)
- Git 标签：<code>turtle-copper-miner-stage1-mottled</code>

#### stage2-weathered — 阶段 2 变体（锈蚀及之后）

- 日期：2026-11-09 14:37
- 说明：来源 <code>氧化铜海龟/copper-miner/锈蚀/{copper_weathered.lua,startup.lua}</code>。
- 文件：[copper_weathered.lua](versions/stage2-weathered/copper_weathered.lua)、[startup.lua](versions/stage2-weathered/startup.lua)
- Git 标签：<code>turtle-copper-miner-stage2-weathered</code>

#### stage3-oxidized — 阶段 3 变体（仅完全氧化）

- 日期：2026-11-09 14:37
- 说明：来源 <code>氧化铜海龟/copper-miner/完全氧化/{copper_oxidized.lua,startup.lua}</code>。
- 文件：[copper_oxidized.lua](versions/stage3-oxidized/copper_oxidized.lua)、[startup.lua](versions/stage3-oxidized/startup.lua)
- Git 标签：<code>turtle-copper-miner-stage3-oxidized</code>

## 使用说明

### 布局
~~~text
      [ 上方容器 ]  ← 铜块来源（每次取 1 块）
            [ 海龟 ]
      [ 下方容器 ]  ← 已氧化铜块输出
      [ 前方工作位 ] ← 放置铜块，等待自然氧化
~~~
- 不用移动、不消耗燃料；只需要海龟能取放物品与 <code>turtle.inspect</code>。
- 选择与目标氧化阶段对应的文件：<code>copper_exposed.lua</code>（斑驳及以上）、<code>copper_weathered.lua</code>（锈蚀及以上）、<code>copper_oxidized.lua</code>（完全氧化）。把对应文件与它的 <code>startup.lua</code> 放到海龟，startup 会选择程序名。
- 前方没有铜块时，若上方有铜块，取 1 块放到前方，并等待其氧化到目标阶段；达到目标后 dig、捡起并丢到下方。
- 未达到目标阶段时按轮询等待；上方无铜块、下方满或背包满时等待重试。
- 任意面红石信号会暂停（完成当前动作后在安全点等待），信号消失恢复。
- 默认不采集涂蜡铜（源码常量 <code>ALSO_WAXED</code> 关闭；需要时手动开启）。

## 协议与接口

接口、方向、配置/数据文件与消息格式见 [PROTOCOL.md](PROTOCOL.md)。

## 已知限制

- 未在本机运行或实机测试；桌面资料没有该程序测试脚本。
- 仅适用于普通铜块的氧化采集；涂蜡铜默认不采。氧化由游戏随机刻驱动，等待时间不确定。
- 空岛/超平坦或模拟刻设置会影响氧化速度。
- 三份文件是并列变体，不是历史版本；归档标签中的 stage 名仅标识目标阶段。
- 依赖 <code>turtle.inspect</code> 返回的方块名；模组改名或不同版本可能不匹配。

## 原始文件与来源

- 来源：桌面 <code>海龟项目汇总/氧化铜海龟/</code> 下的三个变体目录与 <code>氧化铜海龟.zip</code>；全部原始文件保存在 <code>originals/</code>。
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
