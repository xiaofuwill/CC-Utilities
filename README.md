# 切石机过滤海龟 — 创建机械锯过滤槽

**项目分支**：<code>turtle-saw-filter</code>　**版本（旧 → 新）**：<code>v1</code> → <code>v2</code> → <code>v3</code>

**发布标签**：<code>turtle-saw-filter-v3</code>　**原始文件**：<code>originals/</code>　**协议**：[PROTOCOL.md](PROTOCOL.md)

> **AI 开发声明**：根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。

## 简介

配合 Create 模组的机械锯（Mechanical Saw）使用的过滤海龟：上方容器供应物品，海龟把**恰好 1 个物品**放入前方机械锯的过滤槽，把其余物品退回上方容器。旧版（398 行，2026-11-05）开机整圈唤醒邻居；第二版（401 行）增加清空后等待；第三版（504 行，2026-11-07）改为单步唤醒并用朝向状态/锚点恢复，是三版中最新。

## 版本

| 版本 | 日期 | 定位 |
| --- | --- | --- |
| [<code>v1</code>](versions/v1/) | 2026-11-05 | 旧版（398 行） |
| [<code>v2</code>](versions/v2/) | 2026-11-05 | 第二版（401 行） |
| [<code>v3</code>](versions/v3/) | 2026-11-07 | 最新版（504 行） |

### 版本说明

#### v1 — 旧版（398 行）

- 日期：2026-11-05
- 说明：来源 <code>旧版海龟/切石机海龟/saw-filter/saw-filter/</code>。无红石暂停；开机与每 30 秒整圈唤醒邻居。
- 文件：[sawfilter.lua](versions/v1/sawfilter.lua)、[startup.lua](versions/v1/startup.lua)
- Git 标签：<code>turtle-saw-filter-v1</code>

#### v2 — 第二版（401 行）

- 日期：2026-11-05
- 说明：来源 <code>旧版海龟/切石机海龟/切石机过滤海龟V1/</code>、重复副本 <code>切石机海龟1.00/切石机过滤海龟V1/</code> 及两个 ZIP。相对 v1 仅新增 <code>CLEAR_SETTLE=1.0</code>（清空后等待 1 秒）。
- 文件：[sawfilter.lua](versions/v2/sawfilter.lua)、[startup.lua](versions/v2/startup.lua)
- Git 标签：<code>turtle-saw-filter-v2</code>

#### v3 — 最新版（504 行）

- 日期：2026-11-07
- 说明：来源 <code>切石机海龟/saw-filter/</code> 与 <code>切石机海龟.zip</code>。改为单步唤醒 + 朝向状态（<code>heading_state</code>）与锚点方块（<code>ANCHOR_BLOCKS</code>）恢复朝向，<code>ANCHOR_STEP</code> 可配置 0..3。仍无红石暂停。
- 文件：[sawfilter.lua](versions/v3/sawfilter.lua)、[startup.lua](versions/v3/startup.lua)
- Git 标签：<code>turtle-saw-filter-v3</code>

## 使用说明

### 布局
~~~text
      [ 上方容器 ]  ← 放入待过滤物品
            [ 海龟 ]
      [ 前方：Create 机械锯的过滤槽 ]  ← 只放入 1 个物品
~~~
- 启动后先把背包中已有的物品向上推回上方容器；随后从上方箱取物品进入背包。
- 核心规则：背包里**只要有一个槽恰好只有 1 件物品**，就把这个槽的物品放到前方（<code>turtle.place()</code> 依赖前面方块可用），其余槽全部推回上方容器；如果放置失败（例如前方槽位已被占用），视为已满足“恰好 1 个”，不重试放置。
- 仅在上方容器为空时才把多余物品推回上方，避免把机器过滤槽里的东西取回。
- 程序一直在循环中检查上方容器与背包；上方为空、背包为空或背包未清空时分别等待。
- 机械锯需要过滤槽物品匹配配方（如圆石切石）；本程序不读取/设置过滤配方本身。
- 无红石暂停（源码注释明确 “No redstone pause.”）。
- 若需要清空阶段，第二版起在中断后增加 <code>CLEAR_SETTLE=1.0</code> 秒等待再继续；最新版单步转向，不整圈转动。

## 协议与接口

接口、方向、配置/数据文件与消息格式见 [PROTOCOL.md](PROTOCOL.md)。

## 已知限制

- 未在本机运行或实机测试；桌面资料无该程序测试脚本。
- 依赖 Create 模组机械锯的过滤槽语义；不同机械锯/过滤槽行为可能不同。
- 无红石暂停；运行时不识别物品是否已在过滤槽之外。
- 最新版依赖地标方块（默认木桶与机械锯），自定义环境需修改 <code>ANCHOR_BLOCKS</code>/<code>ANCHOR_STEP</code>。
- 目录名 “切石机过滤海龟V1” 不是程序版本号；归档按时间与功能将其标为 v2。

## 原始文件与来源

- 来源：桌面 <code>海龟项目汇总/旧版海龟/切石机海龟/</code> 与 <code>切石机海龟/</code> 下各版本目录及 ZIP；完整原始文件保存在 <code>originals/</code>。
- 按作者说明本程序由 AI 开发；Create、CC:Tweaked 为外部模组。

本分支的原始文件按桌面来源路径原样保存在 <code>originals/</code>，逐文件映射见 [SOURCE-MAP.md](SOURCE-MAP.md)，校验值见 [SHA256SUMS.txt](SHA256SUMS.txt)。文件可在 [versions/](versions/) 下直接取用；归档生成的文档与说明不属于原始资料。

## 文档

- [PROTOCOL.md](PROTOCOL.md) — 协议与接口
- [CHANGELOG.md](CHANGELOG.md) — 版本记录与新旧关系
- [SOURCE-MAP.md](SOURCE-MAP.md) — 原始路径与版本文件映射
- [NOTICE.md](NOTICE.md) — 来源、AI 声明与第三方说明
- [LICENSE](LICENSE) — GNU GPL v3

## 许可证

本分支按 GNU General Public License v3.0（GPL-3.0）发布，全文见 [LICENSE](LICENSE)。根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。
