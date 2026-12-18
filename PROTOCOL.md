# AEGIS Schematic Remote — 监视器远程 UI — 协议与接口说明

**项目分支**：<code>schematic-remote-ui</code>　**版本**：<code>v2.0.0</code>、<code>v2.2.0</code>

[README.md](README.md) · [CHANGELOG.md](CHANGELOG.md) · [SOURCE-MAP.md](SOURCE-MAP.md) · [NOTICE.md](NOTICE.md) · [LICENSE](LICENSE)

协议名：<code>PROTOCOL = "aegis_remote"</code>。rednet 消息均为 Lua 表，用 <code>cmd</code> 区分类型。AEGIS 主电脑的实现不在本仓库，以下行为由本 UI 代码及其注释归纳；实际应答字段以 AEGIS 主电脑版本为准。

## 旧版 v2.0.0
### 发现
1. 广播：<code>rednet.broadcast({cmd="rpc", method="storage.count", args={"minecraft:dirt"}, rid="discover"}, "aegis_remote")</code>。
2. 监听 <code>rednet_message</code>，要求协议为 aegis_remote、消息 <code>cmd == "rpcr"</code>、<code>rid == "discover"</code>，以发送方 id 作为 AEGIS 目标。

### 远端命令
- RPC 包装：<code>rednet.send(aegisId, {cmd="rpc", method=method, args={...}, rid=rid}, "aegis_remote")</code>，并等待同一 aegisId、同协议、<code>cmd=="rpcr"</code> 且 rid 匹配的回包。
- 远端合成：<code>{cmd="remote_craft", name=name, count=count, now=false}</code>。
- 拉取快照/刷新状态：<code>{cmd="remote_pull"}</code>。
- 执行全部/收集：<code>{cmd="remote_do", id="runall"}</code>。

## 新版 v2.2.0
### 发现
1. 广播 <code>{cmd="remote_pull"}</code>（协议 aegis_remote）。
2. 等待 <code>{cmd="remote_snap"}</code> 回包，以发送方 id 作为 AEGIS 主电脑 id，可发现多个 AEGIS 并选择。

### 命令
| 发送 cmd | 字段 | 预期回包 |
| --- | --- | --- |
| <code>remote_pull</code> | 无 | <code>remote_snap</code>（状态快照） |
| <code>remote_search</code> | <code>q</code>（查询字符串） | <code>remote_found</code>，<code>results</code> 为数组，元素含 <code>name</code>、<code>have</code>、可选 <code>fl</code> |
| <code>remote_max</code> | <code>name</code>（物品 ID） | <code>remote_maxr</code>，含 <code>name</code>、<code>max</code>、<code>have</code> |
| <code>remote_craft</code> | <code>name</code>、<code>count</code>、<code>now=false</code>、<code>import</code>（布尔，可选） | 等待 <code>remote_snap</code> 刷新状态 |
| <code>remote_do</code> | <code>id="runall"</code> | 等待确认并排空 stale 快照（源码注释提到 remote_snap） |

说明：纯库存物品（没有配方）不会出现在 <code>remote_search</code> 的结果中，需要用 <code>remote_max</code> 查询现有数量。

### 配置文件 schematic_config.json
已知键：
- <code>aegisId</code>：选定的 AEGIS 主电脑 rednet id（发现后保存/选择）。
- <code>targetChest</code>：目标容器（收集用）。
- <code>autoCraft</code>、<code>autoCollect</code>：自动合成与自动收集开关。
- <code>skipChecked</code>：跳过已勾选/已检查项的行为。
- <code>readMode</code>：读取模式。
（具体类型、默认值与持久化格式以 <code>schematic_craft_ui.lua</code> 为准；原资料未附 schematic_config.json 样例文件。）

## 与主电脑的边界
UI 只发送上述命令并渲染回包/快照；真正的库存统计、合成调度、<code>runall</code> 与 <code>keep_run</code> 等由 AEGIS 主电脑实现，本仓库不包含该实现。

## 相关文档

- [README.md](README.md) — 简介、版本与使用步骤
- [SOURCE-MAP.md](SOURCE-MAP.md) — 原始文件与 versions/ 的对应
- [CHANGELOG.md](CHANGELOG.md) — 新旧版本与差异说明

## 来源与声明

- 来源：桌面单文件 <code>schematic_ui.lua</code>（v2.0.0）与 <code>schematic-craft-ui.zip</code>（内含 v2.2.0 两个文件）；原始文件与 ZIP 保存在本分支 <code>originals/</code>，新版的解压副本在 <code>versions/v2.2.0/</code>。
- 源码头部注明运行要求（Advanced Peripherals blockReader、Create 材料清单、modem、monitor、同网 AEGIS 主电脑）；按作者说明本系列全部由 AI 开发。
- AEGIS 主电脑与其整合包不在本仓库。

本文件由归档整理生成，用于说明接口；具体实现以 <code>versions/</code> 与 <code>originals/</code> 中的源码为准。根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。
