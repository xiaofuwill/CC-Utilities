# 自动合成海龟 — 自学配方系列（木桶版 → E 键版 → 唤醒/上输入）

**项目分支**：<code>turtle-autocraft-learn</code>　**版本（旧 → 新）**：<code>v1</code> → <code>v3</code> → <code>v3.1</code> → <code>v3.1-up-into-bottom</code>

**发布标签**：<code>turtle-autocraft-learn-v3.1-up-into-bottom</code>　**原始文件**：<code>originals/</code>　**协议**：[PROTOCOL.md](PROTOCOL.md)

> **AI 开发声明**：根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。

## 简介

自动合成海龟的“自学”谱系：学习或直接按键把材料放入海龟网格，合成一次后自动记录配方并开始自动合成。V1 使用顶部木桶学习；V3 移除木桶，改为按 E 在自身 3×3 放材料再按 E 学习；V3.1 增加对右侧邻居的唤醒；另有顶部输入版（up into bottom），其余相同。所有版本都用 <code>recipes.json</code>、任意面红石停止、1 秒/10 秒自适应轮询和 1–64 批量上限。

## 版本

| 版本 | 日期 | 定位 |
| --- | --- | --- |
| [<code>v1</code>](versions/v1/) | 2026-10-23 | 最初自学版（木桶学习） |
| [<code>v3</code>](versions/v3/) | 2026-10-27 | E 键 3×3 自学版 |
| [<code>v3.1</code>](versions/v3.1/) | 2026-10-27 | 唤醒右侧版 |
| [<code>v3.1-up-into-bottom</code>](versions/v3.1-up-into-bottom/) | 2026-11-04 | 顶部输入版（最新） |

### 版本说明

#### v1 — 最初自学版（木桶学习）

- 日期：2026-10-23
- 说明：来源 <code>auto_craft/自学合成海龟/</code> 与 <code>auto_craft/自学合成海龟.zip</code>；536 行。顶部木桶中心 9 格放材料，海龟吸走、合成并记录；学习后询问批量上限 1–64。
- 文件：[autocraft.lua](versions/v1/autocraft.lua)、[startup.lua](versions/v1/startup.lua)
- Git 标签：<code>turtle-autocraft-learn-v1</code>

#### v3 — E 键 3×3 自学版

- 日期：2026-10-27
- 说明：来源 <code>auto_craft/自学合成海龟V3/</code> 与 ZIP；591 行。移除木桶：按 E 进入学习模式，把材料直接放在海龟自身 3×3，再按 E 合成并记录；失败则材料保持原样。
- 文件：[autocraft.lua](versions/v3/autocraft.lua)、[startup.lua](versions/v3/startup.lua)
- Git 标签：<code>turtle-autocraft-learn-v3</code>

#### v3.1 — 唤醒右侧版

- 日期：2026-10-27
- 说明：来源 <code>auto_craft/自学合成海龟V3.1/</code>、ZIP 与桌面的重复副本 <code>自学合成海龟V3.1/</code>；648 行。在 V3 基础上开机唤醒右侧的电脑/海龟，并每 30 秒复查一次。
- 文件：[autocraft.lua](versions/v3.1/autocraft.lua)、[startup.lua](versions/v3.1/startup.lua)
- Git 标签：<code>turtle-autocraft-learn-v3.1</code>

#### v3.1-up-into-bottom — 顶部输入版（最新）

- 日期：2026-11-04
- 说明：来源 <code>auto_craft/自学合成海龟 up into bottom/</code>、同名 ZIP 与桌面根目录的同名 ZIP；649 行。输入容器改到上方（pushItems/suckUp），产物仍向下丢；保留右侧唤醒。
- 文件：[autocraft.lua](versions/v3.1-up-into-bottom/autocraft.lua)、[startup.lua](versions/v3.1-up-into-bottom/startup.lua)
- Git 标签：<code>turtle-autocraft-learn-v3.1-up-into-bottom</code>

## 使用说明

### 文件与安装
- 每个版本需要 <code>autocraft.lua</code>（程序）与 <code>startup.lua</code>（开机自启包装）。
- 版本目录中的文件按原始字节复制，可整体放到海龟根目录。

### 布局与行为（V3 / V3.1 / 顶部输入版）
~~~text
[ 顶部容器（仅 up into bottom） ] ← 输入容器（pushItems/suckUp）
[ 前方容器（V3/V3.1） ]          ← 输入容器
        [ Crafty Turtle ]
[ 下方容器 ]                       ← 产物输出
~~~
- 学习：按 <code>E</code> 进入学习模式，把一份合成材料放到海龟自身 3×3；再按 <code>E</code> 合成并记录配方。若合成失败，材料不被移动。学习成功后按提示输入批量上限（1–64）。
- V1（木桶版）：材料放入顶部木桶中间 9 格，海龟吸取、合成、记录；之后同样询问批量。
- V3.1 及顶部输入版：开机唤醒右侧邻居（若其支持 <code>isOn/turnOn</code>），每 30 秒复查。
- 自动合成：从输入容器取材料（v1/v3/v3.1 为前方；顶部输入版为上方），合成产物丢向下方；任意面红石信号会暂停（当前合成结束后），信号消失恢复；材料充足 1 秒/轮，不足 10 秒/轮。
- 需要 Crafty Turtle；建议有线调制解调器以精确取槽，无则回退 <code>suck()</code>（顶部输入版回退 <code>suckUp()</code>）。

## 协议与接口

接口、方向、配置/数据文件与消息格式见 [PROTOCOL.md](PROTOCOL.md)。

## 已知限制

- 未在本机运行或实机测试；本机没有 Lua 解释器，资料也没有这些海龟程序的测试脚本。
- 依赖 Crafty Turtle 与 CC:Tweaked 的 turtle API；唤醒右侧邻居需要邻居外设支持相关方法。
- V1 到 V3 是交互与学习方式的改变（木桶→E 键），并非完整向后兼容的自动升级；配方文件可能需重建。
- 顶部输入版名称中的 “up into bottom” 指从上方输入、产物仍向下；不要误接为输出向上。
- 未验证多海龟同时工作、区块卸载后的朝向等复杂情形；这些版本没有朝向恢复逻辑。

## 原始文件与来源

- 来源：桌面 <code>海龟项目汇总/auto_craft/自学合成海龟/</code>、<code>...V3/</code>、<code>...V3.1/</code>、<code>... up into bottom/</code> 及各 ZIP，加上桌面根目录的重复副本 <code>自学合成海龟V3.1/</code> 与 <code>自学合成海龟 up into bottom.zip</code>；全部原始文件按相对路径保存在本分支 <code>originals/</code>。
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
