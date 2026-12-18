# AEGIS Keep Remote Trigger — Keep 定时触发适配器

**项目分支**：<code>aegis-keep-trigger</code>　**版本（旧 → 新）**：<code>v1.1</code>

**发布标签**：<code>aegis-keep-trigger-v1.1</code>　**原始文件**：<code>originals/</code>　**协议**：[PROTOCOL.md](PROTOCOL.md)

> **AI 开发声明**：根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。

## 简介

运行在另一台带 modem 的 computer / pocket computer / turtle 上，用于发现 AEGIS 主电脑（协议 <code>aegis_remote</code>）并周期性触发 <code>remote_do keep_run</code>。v1.1 修正了发现阶段误用 <code>remote_snap</code> 的问题：发现发送 <code>remote_pull</code>，等待 AEGIS 的 <code>remote_snap</code> 回包。

## 版本

| 版本 | 日期 | 定位 |
| --- | --- | --- |
| [<code>v1.1</code>](versions/v1.1/) | 2026-10-07（文件时间） | 最新（唯一提供版本；旧版未提供） |

### 版本说明

#### v1.1 — 最新（唯一提供版本；旧版未提供）

- 日期：2026-10-07（文件时间）
- 说明：源码头部/版本为 KEEP Remote Trigger v1.1；9,315 B。注释说明 v1.1 修正旧版发现命令：旧版把 remote_snap 当成发现请求，但 remote_snap 是 AEGIS 回包；旧版源码未随资料提供。
- 文件：[keep_trigger.lua](versions/v1.1/keep_trigger.lua)
- Git 标签：<code>aegis-keep-trigger-v1.1</code>

## 使用说明

### 安装与运行
- 把 <code>keep_trigger.lua</code> 复制为程序 <code>keep_trigger</code>，在第二台带 **无线** modem 的电脑/口袋电脑/海龟上运行。
- 用法：
  - <code>keep_trigger</code>：发现 AEGIS 后每 30 秒触发一次；
  - <code>keep_trigger &lt;interval&gt;</code>：自定义间隔（秒）；
  - <code>keep_trigger &lt;interval&gt; &lt;id&gt;</code>：跳过发现，直接指定 AEGIS 的 rednet id。
- AEGIS 主电脑必须开启 rednet（源码/资料说明 AEGIS 只在 IDLE 时接受请求，且只在使用无线 modem 时开启 rednet）；本工具不要用有线 modem。
- 主电脑在忙碌时可能不接受请求；触发不保证每次成功，也没有确认重试机制（以源码为准）。

## 协议与接口

接口、方向、配置/数据文件与消息格式见 [PROTOCOL.md](PROTOCOL.md)。

## 已知限制

- 仅 v1.1 提供；v1.0 未随资料提供，无法归档旧版实现。
- 依赖 AEGIS 主电脑与无线 modem；未实机验证，AEGIS 忙碌/离线时不会触发。
- 发现逻辑只匹配 <code>remote_snap</code> 命令，未校验其它字段；实际 AEGIS 返回格式变化可能影响发现。

## 原始文件与来源

- 来源：桌面单文件 <code>keep_trigger.lua</code>（v1.1，9,315 B，2026-10-07），头部为 “KEEP Remote Trigger v1.1”；完整保存在本分支 <code>originals/keep_trigger.lua</code>。
- AEGIS 主电脑及其整合包不在本仓库；按作者说明本程序由 AI 开发。

本分支的原始文件按桌面来源路径原样保存在 <code>originals/</code>，逐文件映射见 [SOURCE-MAP.md](SOURCE-MAP.md)，校验值见 [SHA256SUMS.txt](SHA256SUMS.txt)。文件可在 [versions/](versions/) 下直接取用；归档生成的文档与说明不属于原始资料。

## 文档

- [PROTOCOL.md](PROTOCOL.md) — 协议与接口
- [CHANGELOG.md](CHANGELOG.md) — 版本记录与新旧关系
- [SOURCE-MAP.md](SOURCE-MAP.md) — 原始路径与版本文件映射
- [NOTICE.md](NOTICE.md) — 来源、AI 声明与第三方说明
- [LICENSE](LICENSE) — GNU GPL v3

## 许可证

本分支按 GNU General Public License v3.0（GPL-3.0）发布，全文见 [LICENSE](LICENSE)。根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。
