# inspectPackage — Create 包裹 NBT 检视器

**项目分支**：<code>create-package-inspector</code>　**版本（旧 → 新）**：<code>snapshot-2026-08-30</code>

**发布标签**：<code>create-package-inspector-snapshot-2026-08-30</code>　**原始文件**：<code>originals/</code>　**协议**：[PROTOCOL.md](PROTOCOL.md)

> **AI 开发声明**：根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。

## 简介

一个小的 CC 调试脚本：读取指定方向容器中指定槽位的物品详情（<code>getItemDetail</code>），递归打印 NBT 表，并在 NBT 中查找 Create 包裹的 <code>address</code> 路径。用于排查 Create 包裹地址与过滤问题。

## 版本

| 版本 | 日期 | 定位 |
| --- | --- | --- |
| [<code>snapshot-2026-08-30</code>](versions/snapshot-2026-08-30/) | 2026-08-30（文件时间） | 最新（唯一提供快照） |

### 版本说明

#### snapshot-2026-08-30 — 最新（唯一提供快照）

- 日期：2026-08-30（文件时间）
- 说明：源码未声明版本号；146 行，4,201 B；以文件日期作为快照标识。
- 文件：[inspectPackage.lua](versions/snapshot-2026-08-30/inspectPackage.lua)
- Git 标签：<code>create-package-inspector-snapshot-2026-08-30</code>

## 使用说明

### 用法
- 把 <code>inspectPackage.lua</code> 放到电脑，运行 <code>inspectPackage &lt;side&gt; [slot]</code>。
- <code>side</code> 为 CC 方向名（left/right/top/bottom/front/back 等），<code>slot</code> 默认 1；未给参数时默认 <code>left 1</code>。
- 目标方向必须是 inventory 外设（箱子、木桶、海龟等）；脚本通过 <code>peripheral.wrap(side)</code> 访问，若没有 <code>list</code> 方法则提示 not an inventory。
- 输出：槽位物品的底层 detail 表（递归 NBT）以及查找到的 Create 包裹 <code>address</code> 字段。
- 只读，不修改容器内容。

## 协议与接口

接口、方向、配置/数据文件与消息格式见 [PROTOCOL.md](PROTOCOL.md)。

## 已知限制

- 只读检视，不验证包裹地址是否会被 Create 接受；依赖 CC:Tweaked 与 Create 版本返回的 item detail/NBT 结构。
- 递归打印深/大 NBT 时可能刷屏；未做分页或过滤。
- 无版本号；<code>snapshot-2026-08-30</code> 是归档快照标识。没有实机测试记录。

## 原始文件与来源

- 来源：桌面单文件 <code>inspectPackage.lua</code>（4,201 B，2026-08-30）；完整保存在本分支 <code>originals/inspectPackage.lua</code>。
- 面向 Create 的包裹物品 NBT；Create 模组不在本仓库。按作者说明本程序由 AI 开发。

本分支的原始文件按桌面来源路径原样保存在 <code>originals/</code>，逐文件映射见 [SOURCE-MAP.md](SOURCE-MAP.md)，校验值见 [SHA256SUMS.txt](SHA256SUMS.txt)。文件可在 [versions/](versions/) 下直接取用；归档生成的文档与说明不属于原始资料。

## 文档

- [PROTOCOL.md](PROTOCOL.md) — 协议与接口
- [CHANGELOG.md](CHANGELOG.md) — 版本记录与新旧关系
- [SOURCE-MAP.md](SOURCE-MAP.md) — 原始路径与版本文件映射
- [NOTICE.md](NOTICE.md) — 来源、AI 声明与第三方说明
- [LICENSE](LICENSE) — GNU GPL v3

## 许可证

本分支按 GNU General Public License v3.0（GPL-3.0）发布，全文见 [LICENSE](LICENSE)。根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。
