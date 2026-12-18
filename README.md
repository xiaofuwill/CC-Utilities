# 自动合成海龟 — 双源供料（前方 + 上方）

**项目分支**：<code>turtle-autocraft-dual-source</code>　**版本（旧 → 新）**：<code>v1</code> → <code>v2</code>

**发布标签**：<code>turtle-autocraft-dual-source-v2</code>　**原始文件**：<code>originals/</code>　**协议**：[PROTOCOL.md](PROTOCOL.md)

> **AI 开发声明**：根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。

## 简介

在自动合成海龟上增加第二个取料容器：学习配方后分别从前箱与上箱各抽 1 个物品读出物品 ID，自动标记每种材料的来源；自动合成时优先从标记的容器取料，来源不足时切换到另一个容器。产物始终丢到下方；支持红石暂停、1 秒/10 秒自适应轮询与 1–64 批量上限。本分支包含旧版（2026-11-04）与新版（2026-11-12）。

## 版本

| 版本 | 日期 | 定位 |
| --- | --- | --- |
| [<code>v1</code>](versions/v1/) | 2026-11-04 | 旧版（812 行） |
| [<code>v2</code>](versions/v2/) | 2026-11-12 | 新版（957 行） |

### 版本说明

#### v1 — 旧版（812 行）

- 日期：2026-11-04
- 说明：来源 <code>auto_craft/dual-source-autocraft/dual-source-autocraft/</code>、<code>auto_craft/dual-source-autocraft.zip</code>、<code>旧版海龟/俩物品合成海龟/dual-source-autocraft/</code> 与 <code>旧版海龟/俩物品合成海龟.zip</code>（后两组为原目录/压缩包副本）。
- 文件：[autocraft.lua](versions/v1/autocraft.lua)、[startup.lua](versions/v1/startup.lua)
- Git 标签：<code>turtle-autocraft-dual-source-v1</code>

#### v2 — 新版（957 行）

- 日期：2026-11-12
- 说明：来源 <code>dual-source-autocraft/dual-source-autocraft/</code> 与 <code>dual-source-autocraft.zip</code>。相对旧版：开机与每 30 秒整圈唤醒邻居扫描；<code>front_marker</code> 记录前方容器方块并在每次开机恢复朝向；红石暂停期间仍继续唤醒扫描。
- 文件：[autocraft.lua](versions/v2/autocraft.lua)、[startup.lua](versions/v2/startup.lua)
- Git 标签：<code>turtle-autocraft-dual-source-v2</code>

## 使用说明

### 布局
~~~text
      [ 上方容器（top） ]   ← 第二取料源
            [ 海龟 ]
      [ 下方容器（bottom）]  ← 产物输出
      [ 前方容器（front） ]  ← 第一取料源
~~~
- 需要 Crafty Turtle。
- 学习：把一份材料放到海龟自身 3×3（槽位 1,2,3,5,6,7,9,10,11），按 <code>E</code> 学习并合成一次；成功后按提示输入批量上限（1–64）。
- 学习完成后，程序会从前箱与上箱各抽 1 个物品读出 ID，用来自动标记每种材料来自哪个容器。**请确保学习时两个容器里都有能代表材料来源的物品**。
- 自动合成：按标记来源取料；某来源不足时自动切换到另一个容器。产物丢到下方；任意面红石信号暂停（等当前合成结束），信号消失恢复。
- 轮询：材料充足 1 秒/轮，不足 10 秒/轮。建议使用有线调制解调器以精确取槽；无调制解调器时回退 <code>suck()</code>（前方）与 <code>suckUp()</code>（上方）。
- 配方保存在 <code>recipes.json</code>；相同输出覆盖旧配方，材料签名重复则删除。

## 协议与接口

接口、方向、配置/数据文件与消息格式见 [PROTOCOL.md](PROTOCOL.md)。

## 已知限制

- 未在本机运行或实机测试；本机无 Lua 解释器，资料没有该程序的测试脚本。
- 依赖 Crafty Turtle 及 turtle 物品 API；来源探测依赖学习时两个容器内都有可读物品。
- 新版 <code>front_marker</code> 依据前方容器方块名搜索，要求重启后周围仍是同种方块；复杂环境/中途转向仍可能失效。
- 两版差异仅根据源码与文件说明整理；旧版没有整圈扫描与朝向恢复。
- 未验证多海龟/多玩家并发、区块卸载的影响。

## 原始文件与来源

- 来源：桌面 <code>海龟项目汇总/</code> 下 <code>auto_craft/dual-source-autocraft/</code>、<code>旧版海龟/俩物品合成海龟/</code>、<code>dual-source-autocraft/</code> 及对应 ZIP；完整原始文件保存在 <code>originals/</code>。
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
