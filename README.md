# 自动合成海龟 — 木桶学习配方（单源）

**项目分支**：<code>turtle-autocraft-barrel</code>　**版本（旧 → 新）**：<code>v1</code> → <code>v2</code>

**发布标签**：<code>turtle-autocraft-barrel-v2</code>　**原始文件**：<code>originals/</code>　**协议**：[PROTOCOL.md](PROTOCOL.md)

> **AI 开发声明**：根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。

## 简介

运行在 Crafty Turtle 上的单源自动合成程序：把材料放在顶部木桶中间 9 格，海龟吸取、合成并记录配方；之后从前方容器提取材料、合成并把产物丢到下方容器。支持红石停止、1 秒/10 秒自适应轮询与批量上限。桌面资料包含旧版（auto_craft/autocraft.lua 与学习配方海龟副本，2026-08-10）和根目录的较新版本（autocraft.lua，2026-08-27）。

## 版本

| 版本 | 日期 | 定位 |
| --- | --- | --- |
| [<code>v1</code>](versions/v1/) | 2026-08-10 | 旧版（木桶学习） |
| [<code>v2</code>](versions/v2/) | 2026-08-27 | 较新版（根目录 autocraft.lua） |

### 版本说明

#### v1 — 旧版（木桶学习）

- 日期：2026-08-10
- 说明：来自 <code>auto_craft/autocraft.lua</code>（14,979 B，492 行）及 <code>auto_craft/学习配方海龟/</code>、<code>auto_craft/学习配方海龟.zip</code> 副本；配套 <code>auto_craft/startup.lua</code>。
- 文件：[autocraft.lua](versions/v1/autocraft.lua)、[startup.lua](versions/v1/startup.lua)
- Git 标签：<code>turtle-autocraft-barrel-v1</code>

#### v2 — 较新版（根目录 autocraft.lua）

- 日期：2026-08-27
- 说明：来自桌面的根目录 <code>autocraft.lua</code>（16,447 B，527 行）；启动脚本沿用 <code>auto_craft/startup.lua</code>。未附变更说明；两版差异见 versions/ 中的原文件。
- 文件：[autocraft.lua](versions/v2/autocraft.lua)、[startup.lua](versions/v2/startup.lua)
- Git 标签：<code>turtle-autocraft-barrel-v2</code>

## 使用说明

### 布局
~~~text
      [ 木桶（上方，27 格）] ← 中间 9 格放材料学配方
            [ 海龟 ]
      [ 容器（下方）]       ← 产物输出
      [ 容器（前方）]       ← 自动合成时取料
~~~
- 海龟必须是 **Crafty Turtle**（具备合成能力）。
- 任意一侧有红石信号时停止（完成当前合成后休眠）；信号消失后恢复。
- 安装：将 <code>autocraft.lua</code> 复制为海龟上的程序（或按 startup.lua 的调用方式），<code>startup.lua</code> 放在启动目录。

### 学习配方
1. 在顶部木桶中间的 9 格放入一次合成所需的材料。
2. 海龟吸取材料、合成并记录配方到 <code>recipes.json</code>。
3. 相同输出会覆盖旧配方；材料签名重复的配方会被删除。学习后按源码提示设置批量上限（1–64）。

### 自动合成
- 从前方容器提取配方所需材料，合成后产物丢到下方容器。
- 轮询间隔：材料充足 1 秒/轮，不足 10 秒/轮。
- v1 注释说明推荐有线调制解调器以精确取槽，无调制解调器回退 <code>suck()</code>。

## 协议与接口

接口、方向、配置/数据文件与消息格式见 [PROTOCOL.md](PROTOCOL.md)。

## 已知限制

- 未在本机重新运行或实机测试；本机无 Lua 解释器，桌面资料也没有该程序的测试脚本。
- 依赖 Crafty Turtle（或具备相同 turtle.craft 行为的海龟）与 CC:Tweaked 物品 API。
- v1 与 v2 之间没有随附变更日志，仅按桌面文件时间与内容区分；无法确认 v2 新增细节，请对照 versions/ 源文件。
- 未在其它方块的相邻面上验证；不要在水下/无容器环境下运行。

## 原始文件与来源

- 来源：桌面 <code>海龟项目汇总/auto_craft/autocraft.lua</code>、<code>auto_craft/startup.lua</code>、<code>auto_craft/学习配方海龟/</code>、<code>auto_craft/学习配方海龟.zip</code>，以及根目录 <code>autocraft.lua</code>；全部原始文件保存在本分支 <code>originals/</code>。
- 按作者说明本程序由 AI 开发；Crafty Turtle 与 ComputerCraft/CC:Tweaked 为外部模组。

本分支的原始文件按桌面来源路径原样保存在 <code>originals/</code>，逐文件映射见 [SOURCE-MAP.md](SOURCE-MAP.md)，校验值见 [SHA256SUMS.txt](SHA256SUMS.txt)。文件可在 [versions/](versions/) 下直接取用；归档生成的文档与说明不属于原始资料。

## 文档

- [PROTOCOL.md](PROTOCOL.md) — 协议与接口
- [CHANGELOG.md](CHANGELOG.md) — 版本记录与新旧关系
- [SOURCE-MAP.md](SOURCE-MAP.md) — 原始路径与版本文件映射
- [NOTICE.md](NOTICE.md) — 来源、AI 声明与第三方说明
- [LICENSE](LICENSE) — GNU GPL v3

## 许可证

本分支按 GNU General Public License v3.0（GPL-3.0）发布，全文见 [LICENSE](LICENSE)。根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。
