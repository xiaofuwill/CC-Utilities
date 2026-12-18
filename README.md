# CC 门禁 / 警报器（Player Detector for SouthCoast Hall）

**项目分支**：<code>cc-gate-alarm</code>　**版本（旧 → 新）**：<code>v3.0-source-2026-08-24</code> → <code>v3.0-revised-2026-08-24</code> → <code>v3.0-record-2026-08-25</code> → <code>v3.0-final-2026-08-25</code> → <code>v3.0-current-2026-10-07</code>

**发布标签**：<code>cc-gate-alarm-v3.0-current-2026-10-07</code>　**原始文件**：<code>originals/</code>　**协议**：[PROTOCOL.md](PROTOCOL.md)

> **AI 开发声明**：根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。

## 简介

基于 Advanced Peripherals 的 playerDetector 与 ChatBox 外设的玩家侦测门禁/警报器脚本。它轮询侦测范围内的玩家，对非白名单访客记录到访离开、在监控屏显示、发出红石脉冲并通知在线白名单玩家；支持白名单/管理员、访客日志、隐藏的终端与聊天管理命令。桌面资料包含同一谱系的 5 个快照（旧版源码 → 改版 → 记录改版 → 最终版 → 当前 CC门禁）。

## 版本

| 版本 | 日期 | 定位 |
| --- | --- | --- |
| [<code>v3.0-source-2026-08-24</code>](versions/v3.0-source-2026-08-24/) | 2026-08-24 | 旧版（最早快照） |
| [<code>v3.0-revised-2026-08-24</code>](versions/v3.0-revised-2026-08-24/) | 2026-08-24 | 改版 |
| [<code>v3.0-record-2026-08-25</code>](versions/v3.0-record-2026-08-25/) | 2026-08-25 | 记录改版（CC玩家侦测） |
| [<code>v3.0-final-2026-08-25</code>](versions/v3.0-final-2026-08-25/) | 2026-08-25 | 最终版（08-25） |
| [<code>v3.0-current-2026-10-07</code>](versions/v3.0-current-2026-10-07/) | 2026-10-07 | 当前版（最新） |

### 版本说明

#### v3.0-source-2026-08-24 — 旧版（最早快照）

- 日期：2026-08-24
- 说明：原目录 <code>CC警报器（旧版）/源码/</code>；radia.lua 34,622 B（08-24 22:51），配置文件 156 B。源码头部只声明 Version 3.0。
- 文件：[radia.lua](versions/v3.0-source-2026-08-24/radia.lua)、[player_config.txt](versions/v3.0-source-2026-08-24/player_config.txt)、[startup.lua](versions/v3.0-source-2026-08-24/startup.lua)
- Git 标签：<code>cc-gate-alarm-v3.0-source-2026-08-24</code>

#### v3.0-revised-2026-08-24 — 改版

- 日期：2026-08-24
- 说明：原目录 <code>CC警报器（旧版）/改版/</code>；37,992 B（08-24 23:47），配置文件 156 B。未附变更说明。
- 文件：[radia.lua](versions/v3.0-revised-2026-08-24/radia.lua)、[player_config.txt](versions/v3.0-revised-2026-08-24/player_config.txt)、[startup.lua](versions/v3.0-revised-2026-08-24/startup.lua)
- Git 标签：<code>cc-gate-alarm-v3.0-revised-2026-08-24</code>

#### v3.0-record-2026-08-25 — 记录改版（CC玩家侦测）

- 日期：2026-08-25
- 说明：原目录 <code>CC警报器（旧版）/改版/记录改版/</code>；40,304 B（08-25 09:55），配置 140 B，另附 <code>CC玩家侦测.zip</code>。
- 文件：[radia.lua](versions/v3.0-record-2026-08-25/radia.lua)、[player_config.txt](versions/v3.0-record-2026-08-25/player_config.txt)、[startup.lua](versions/v3.0-record-2026-08-25/startup.lua)、[CC玩家侦测.zip](versions/v3.0-record-2026-08-25/CC玩家侦测.zip)
- Git 标签：<code>cc-gate-alarm-v3.0-record-2026-08-25</code>

#### v3.0-final-2026-08-25 — 最终版（08-25）

- 日期：2026-08-25
- 说明：原目录 <code>CC警报器（旧版）/改版/记录改版/最终版/</code>；39,879 B（08-25 10:32），配置 122 B，另附 <code>CC门禁.zip</code>。
- 文件：[radia.lua](versions/v3.0-final-2026-08-25/radia.lua)、[player_config.txt](versions/v3.0-final-2026-08-25/player_config.txt)、[startup.lua](versions/v3.0-final-2026-08-25/startup.lua)、[CC门禁.zip](versions/v3.0-final-2026-08-25/CC门禁.zip)
- Git 标签：<code>cc-gate-alarm-v3.0-final-2026-08-25</code>

#### v3.0-current-2026-10-07 — 当前版（最新）

- 日期：2026-10-07
- 说明：桌面 <code>CC门禁/</code>；39,857 B（10-07 14:09），配置 122 B。相对最终版仅三处差异：默认 range 64→48、Toast 文案“南海岸工业区”→“任务区”、MONITOR_TITLE “SouthCoast Visitors”→“Task Area Visitors”；其余相同。
- 文件：[radia.lua](versions/v3.0-current-2026-10-07/radia.lua)、[player_config.txt](versions/v3.0-current-2026-10-07/player_config.txt)、[startup.lua](versions/v3.0-current-2026-10-07/startup.lua)
- Git 标签：<code>cc-gate-alarm-v3.0-current-2026-10-07</code>

## 使用说明

### 需要的设备与模组
- 电脑（建议高级电脑）加 **Advanced Peripherals** 的 <code>playerDetector</code> 外设。
- 提供 <code>chatBox</code> 外设的模组（提供玩家定向提示方法；不同模组的 chatBox 方法不同，脚本会探测可用方法并回退）。
- 可选：监视器（monitor，至少 2×2 才能正常排版）；红石输出接在电脑 **bottom（下方）** 侧。
- 源码注释要求 CC:Tweaked 与相应外设；依赖的模组版本需自行确认。

### 安装
1. 把 <code>radia.lua</code> 复制为程序 <code>radia</code>（CC 会解析 .lua 扩展名）。
2. 把 <code>startup.lua</code> 放在启动目录，开机运行 <code>radia</code>。
3. **重要**：源码读取的配置文件名是 <code>player_config</code>（没有 .txt 扩展名），桌面提供的是 <code>player_config.txt</code>。部署时请把 <code>player_config.txt</code> 复制/改名为 <code>player_config</code>，否则程序会回退到默认配置（默认 range=48、registered/admin 都是 FFFawa）。
4. 首次启动若 <code>deviceCode</code> 为空，终端会提示输入 3 位字母数字设备码并保存。

### 使用
- 终端按 <code>P</code>：进入本地隐藏的 registered / admin / range 管理界面（add / del / show / back / q）。
- 聊天命令（仅 <code>admin</code> 列表中的玩家）：<code>:edit</code> 进入菜单；<code>:edit CODE</code> 输入设备码授权 300 秒；<code>:edit 1 add 玩家名</code>、<code>:edit 1 del 玩家名</code>、<code>:edit 1 show</code>、<code>:edit r 64</code>、<code>:edit q</code>。
- 白名单 = registered ∪ admin（大小写不敏感）。只有非白名单玩家计入访客、触发红石脉冲和监控屏记录。
- 日志：<code>visit_log.txt</code> 与 <code>visitor_log.txt</code>（运行时生成）。监控屏只显示非白名单访客的最近到离记录。

### 配置（player_config，Lua 表，由 textutils.serialize 写入）
默认值（当前版）：<code>range=48</code>、<code>pollInterval=1</code>、<code>leaveGrace=1</code>、<code>registered={"FFFawa"}</code>、<code>admin={"FFFawa"}</code>、<code>deviceCode=""</code>。仓库中当前版附带的 <code>player_config.txt</code> 为 range=256、pollInterval=1、leaveGrace=1、registered=admin={FFFawa}。该文件是游戏内玩家名示例，不含密码或令牌。

## 协议与接口

接口、方向、配置/数据文件与消息格式见 [PROTOCOL.md](PROTOCOL.md)。

## 已知限制

- 没有真机测试记录随资料提供；chatBox 外设由哪个模组提供、具体方法签名能否匹配需要在实际环境中确认（源码已做多级回退但未验证所有版本）。
- 必须把随附的 <code>player_config.txt</code> 改名为 <code>player_config</code> 才会被源码读取，否则使用默认配置。
- 各快照源码内部都写 Version 3.0；仓库的 <code>v3.0-...-日期</code> 标签是为了区分旧版/新版而加的归档命名，不代表源码声明了 5 个正式版本。
- 源码只提供了当前版相对最终版的三处差异；其他快照之间没有随附变更记录，未逐项比对。
- 红石输出固定为 bottom 侧、脉冲时长为源码中的 0.5 秒；未做跨维度/离线玩家通知验证。

## 原始文件与来源

- 来源目录：桌面 <code>CC警报器（旧版）/</code>（15 个文件，含源码、改版、记录改版/CC玩家侦测、最终版及其 ZIP）与 <code>CC门禁/</code>（当前版 3 个文件），共 18 个文件，全部原样保存在本分支 <code>originals/</code>。
- 当前版源码头部：<code>Player Detector For SouthCoast Hall Version 3.0</code>、<code>created by Trae AI</code>。按作者说明，整个系列为 AI 开发。
- 归档标签的日期取自文件修改时间；源码未给出各快照的独立版本号。
- 配置中的 FFFawa 是游戏内玩家名示例；仓库不包含任何真实密码、令牌或私钥。

本分支的原始文件按桌面来源路径原样保存在 <code>originals/</code>，逐文件映射见 [SOURCE-MAP.md](SOURCE-MAP.md)，校验值见 [SHA256SUMS.txt](SHA256SUMS.txt)。文件可在 [versions/](versions/) 下直接取用；归档生成的文档与说明不属于原始资料。

## 文档

- [PROTOCOL.md](PROTOCOL.md) — 协议与接口
- [CHANGELOG.md](CHANGELOG.md) — 版本记录与新旧关系
- [SOURCE-MAP.md](SOURCE-MAP.md) — 原始路径与版本文件映射
- [NOTICE.md](NOTICE.md) — 来源、AI 声明与第三方说明
- [LICENSE](LICENSE) — GNU GPL v3

## 许可证

本分支按 GNU General Public License v3.0（GPL-3.0）发布，全文见 [LICENSE](LICENSE)。根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。
