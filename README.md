# AEGIS 配方导出数据 factory_recipes.json

**项目分支**：<code>aegis-recipe-data</code>　**版本（旧 → 新）**：<code>snapshot-2026-09-06</code>

**发布标签**：<code>aegis-recipe-data-snapshot-2026-09-06</code>　**原始文件**：<code>originals/</code>　**协议**：[PROTOCOL.md](PROTOCOL.md)

> **AI 开发声明**：根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。

## 简介

AEGIS 导出的配方数据文件 <code>factory_recipes.json</code>（45,134 B），不是可执行程序。数据包含 179 条主配方与 3 条替代配方，记录了输出物品、机器名、输出数量与 3×3 材料表；可用于配方查询工具（如 <code>gh-recipe-tester</code>）的测试样例或数据备份。

## 版本

| 版本 | 日期 | 定位 |
| --- | --- | --- |
| [<code>snapshot-2026-09-06</code>](versions/snapshot-2026-09-06/) | 2026-09-06（exported_at） | 最新（唯一数据导出） |

### 版本说明

#### snapshot-2026-09-06 — 最新（唯一数据导出）

- 日期：2026-09-06（exported_at）
- 说明：<code>exported_at = 1788699567551</code>，即 UTC 2026-09-06 12:59:27.551；文件修改时间为 2026-10-31。数据规模：recipes 179、alt_recipes 3、fluid_recipes 0、fluid_alt_recipes 0、machine_labels 0。
- 文件：[factory_recipes.json](versions/snapshot-2026-09-06/factory_recipes.json)
- Git 标签：<code>aegis-recipe-data-snapshot-2026-09-06</code>

## 使用说明

### 用途
- 作为 AEGIS 配方数据的离线备份、格式参考或读取测试样例。
- 使用任意支持 UTF-8 JSON 的工具加载；顶层为对象，键如下：
  - <code>exported_at</code>：导出时间，Unix 毫秒时间戳（示例值 1788699567551 = 2026-09-06T12:59:27.551Z）。
  - <code>recipes</code>：以输出物品 ID 为键的对象；每项为单个配方对象。
  - <code>alt_recipes</code>：以输出物品 ID 为键的对象；每项是配方对象数组（替代配方）。
  - <code>fluid_recipes</code>、<code>fluid_alt_recipes</code>：液体配方对象（本份数据为空对象）。
  - <code>machine_labels</code>：机器显示名映射（本份数据为空对象）。
- 数据中的机器名（如 turtle_1、turtle_21、turtle_22、turtle_67）来自导出时的 AEGIS 环境，不代表当前环境存在这些机器。

## 协议与接口

接口、方向、配置/数据文件与消息格式见 [PROTOCOL.md](PROTOCOL.md)。

## 已知限制

- 只有数据文件，没有 AEGIS 源码；字段语义（如 <code>imported</code>、<code>method</code> 的其它可能取值）来自样例与字段名，无法从本资料确认所有枚举值。
- 导出内容反映导出时的整合包/机器环境，机器名不可移植；不保证配方覆盖完整或与当前游戏版本匹配。
- 文件不是程序，无法执行；用于测试工具时请注意测试会请求 GitHub 而非本地文件（除非工具支持本地）。

## 原始文件与来源

- 来源：桌面单文件 <code>factory_recipes.json</code>（45,134 B；<code>exported_at</code> = 1788699567551，文件修改时间 2026-10-31），完整保存在本分支 <code>originals/factory_recipes.json</code>。
- 数据由 AEGIS 导出；按作者说明整个系列均由 AI 开发，本数据文件与整理文档同属该 AI 开发系列。AEGIS 主电脑与整合包不在本仓库。

本分支的原始文件按桌面来源路径原样保存在 <code>originals/</code>，逐文件映射见 [SOURCE-MAP.md](SOURCE-MAP.md)，校验值见 [SHA256SUMS.txt](SHA256SUMS.txt)。文件可在 [versions/](versions/) 下直接取用；归档生成的文档与说明不属于原始资料。

## 文档

- [PROTOCOL.md](PROTOCOL.md) — 协议与接口
- [CHANGELOG.md](CHANGELOG.md) — 版本记录与新旧关系
- [SOURCE-MAP.md](SOURCE-MAP.md) — 原始路径与版本文件映射
- [NOTICE.md](NOTICE.md) — 来源、AI 声明与第三方说明
- [LICENSE](LICENSE) — GNU GPL v3

## 许可证

本分支按 GNU General Public License v3.0（GPL-3.0）发布，全文见 [LICENSE](LICENSE)。根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。
