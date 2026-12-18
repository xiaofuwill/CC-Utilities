# CC 门禁 / 警报器（Player Detector for SouthCoast Hall） — 协议与接口说明

**项目分支**：<code>cc-gate-alarm</code>　**版本**：<code>v3.0-source-2026-08-24</code>、<code>v3.0-revised-2026-08-24</code>、<code>v3.0-record-2026-08-25</code>、<code>v3.0-final-2026-08-25</code>、<code>v3.0-current-2026-10-07</code>

[README.md](README.md) · [CHANGELOG.md](CHANGELOG.md) · [SOURCE-MAP.md](SOURCE-MAP.md) · [NOTICE.md](NOTICE.md) · [LICENSE](LICENSE)

## 运行模型
<code>radia.lua</code> 并行运行 <code>pollLoop</code>、<code>uiLoop</code>、<code>pulserLoop</code>、<code>sendLoop</code>、<code>chatLoop</code>（<code>parallel.waitForAny</code>；无 parallel 时只跑 pollLoop）。外设发现：
- <code>playerDetector = peripheral.find("playerDetector")</code>
- <code>monitor = peripheral.find("monitor")</code>（可选）
- <code>chatBox</code> 每 30 秒通过 <code>peripheral.getNames()</code> / <code>peripheral.getType()</code> 动态扫描
- 红石脉冲通过 <code>redstone.setOutput(side, true/false)</code> 在 <code>pulserLoop</code> 中执行

## 配置文件 player_config
档案由 <code>textutils.serialize</code> 写为 Lua 表，启动时 <code>textutils.unserialize</code> 并与 DEFAULT_CONFIG 合并。
| 键 | 说明 | 当前版默认 |
| --- | --- | --- |
| <code>range</code> | <code>playerDetector.getPlayersInRange(range)</code> 的半径 | 48 |
| <code>pollInterval</code> | 轮询间隔秒 | 1 |
| <code>leaveGrace</code> | 玩家消失后连续未侦测到多少次才判定离开 | 1 |
| <code>registered</code> | 注册白名单玩家列表 | {"FFFawa"} |
| <code>admin</code> | 管理员列表（可聊天管理） | {"FFFawa"} |
| <code>deviceCode</code> | 3 位字母数字设备授权码，首次为空时终端提示设置 | "" |

<code>registered</code> 与 <code>admin</code> 中的玩家（大小写不敏感）都按白名单处理：只记录普通日志，不计访客、不发进入通知、不触发红石脉冲。源码头部注释中的 blacklist/special 等旧字段在旧快照里可能出现，实际行为以对应版本源码为准。

## 玩家侦测与通知流程
1. 每个 pollInterval 秒调用 <code>detector.getPlayersInRange(config.range)</code>。
2. 新出现的玩家（presentCount 从 1 开始）：向其发送欢迎提示；若 chatBox 有 <code>sendFormattedToastToPlayer</code> 且支持富文本，使用 <code>TITLE_JSON</code> + <code>MESSAGE_JSON_FMT</code> 格式，否则发送纯文本 Welcome 消息。
3. 非白名单玩家：记录到达时间与最近访客、刷新监视器、写 <code>visit_log.txt</code>，向范围内的其他白名单玩家发送 <code>&lt;玩家名&gt; 玩家进入侦测区</code>，并在 bottom 侧发 0.5 秒红石脉冲。
4. 玩家从范围内消失：absentCount+1，达到 leaveGrace 后移除；非白名单玩家若已有到达记录则向 <code>visitor_log.txt</code> 写一行到离记录，并刷新监视器；白名单玩家只写普通日志。

## ChatBox 发送适配
发送队列 <code>enqueueSend</code> / <code>sendLoop</code>，同一消息最多重试 3 次（SEND_MAX_RETRIES）。调用优先级：
1. 若消息为 formatted 且外设有 <code>sendFormattedToastToPlayer</code>：<code>sendFormattedToastToPlayer(messageJson, titleJson, recipient, prefix, brackets, bracketColor, range, utf8Support)</code>。
2. 否则若外设有 <code>sendMessageToPlayer</code>：<code>sendMessageToPlayer(toastMsg, recipient, prefix, brackets, bracketColor, range or 64, true)</code>。
3. 回退 <code>sendToastToPlayer(toastMsg, "INFO", recipient)</code> 以及候选方法 <code>sendMessageToPlayer</code> / <code>sendMessage</code> / <code>sendToPlayer</code> / <code>ssendMessageToPlayer</code>。
4. 无 chatBox 时退避重试。不同模组的 chatBox 方法签名可能不同，源码通过 <code>pcall</code> 与能力检测适配。

## 管理命令与授权
- 终端按 <code>P</code> 打开本地隐藏编辑器，管理 registered/admin/range（add、del、show、back、q）。
- 聊天 <code>:edit</code> 仅 <code>cfg.admin</code> 中的玩家可用；设备码正确（<code>:edit CODE</code>）后授权 300 秒（AUTH_TTL=300）；错误码静默；未授权时提示未授权。命令格式：<code>:edit 1 add 玩家名</code>、<code>:edit 1 del 玩家名</code>、<code>:edit 1 show</code>、<code>:edit r &lt;数字&gt;</code>、<code>:edit q</code>。修改后保存并写日志，并通知其他管理员；q 退出撤销授权。
- 启动时若 <code>deviceCode</code> 为空，终端提示输入 3 位字母数字并保存。

## 日志与监视器格式
- <code>visit_log.txt</code>：每行以 UTC ISO 时间开头的文本日志（appendLog）。
- <code>visitor_log.txt</code>：每行 <code>[到达 YYYY-MM-DD HH:MM:SS - 离开 YYYY-MM-DD HH:MM:SS] 玩家名</code>；启动时回读并刷新监视器。
- 监视器标题：<code>=== &lt;MONITOR_TITLE&gt; &lt;MM-DD&gt; ===</code>；只显示非白名单访客的最近记录，新记录在上；行格式 <code>name  HH:MM-HH:MM</code> 或未离开时的 <code>name  HH:MM-</code>。

## 可改文本常量
源码顶部可改：<code>TITLE_JSON</code>、<code>MESSAGE_JSON_FMT</code>、<code>CHAT_PREFIX</code>（当前“南海岸中央计算机”）、<code>DEFAULT_BRACKETS</code>、<code>DEFAULT_BRACKET_COLOR</code>、<code>MONITOR_TITLE</code>（当前 “Task Area Visitors”），以及默认 range 与欢迎文案。当前版与最终版的差异仅涉及 range 默认值、Toast 文案与监视器标题。

## 相关文档

- [README.md](README.md) — 简介、版本与使用步骤
- [SOURCE-MAP.md](SOURCE-MAP.md) — 原始文件与 versions/ 的对应
- [CHANGELOG.md](CHANGELOG.md) — 新旧版本与差异说明

## 来源与声明

- 来源目录：桌面 <code>CC警报器（旧版）/</code>（15 个文件，含源码、改版、记录改版/CC玩家侦测、最终版及其 ZIP）与 <code>CC门禁/</code>（当前版 3 个文件），共 18 个文件，全部原样保存在本分支 <code>originals/</code>。
- 当前版源码头部：<code>Player Detector For SouthCoast Hall Version 3.0</code>、<code>created by Trae AI</code>。按作者说明，整个系列为 AI 开发。
- 归档标签的日期取自文件修改时间；源码未给出各快照的独立版本号。
- 配置中的 FFFawa 是游戏内玩家名示例；仓库不包含任何真实密码、令牌或私钥。

本文件由归档整理生成，用于说明接口；具体实现以 <code>versions/</code> 与 <code>originals/</code> 中的源码为准。根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。
