# AEGIS Keep Remote Trigger — Keep 定时触发适配器 — 协议与接口说明

**项目分支**：<code>aegis-keep-trigger</code>　**版本**：<code>v1.1</code>

[README.md](README.md) · [CHANGELOG.md](CHANGELOG.md) · [SOURCE-MAP.md](SOURCE-MAP.md) · [NOTICE.md](NOTICE.md) · [LICENSE](LICENSE)

协议名：<code>PROTOCOL = "aegis_remote"</code>。

## 发现
1. 广播：<code>rednet.broadcast({cmd="remote_pull"}, "aegis_remote")</code>。
2. 等待 <code>rednet_message</code>，协议为 aegis_remote 且消息 <code>cmd == "remote_snap"</code> 的发送方 id 作为 AEGIS 目标。
3. v1.1 移除了旧版将 <code>remote_snap</code> 当作发现请求的错误；<code>remote_snap</code> 是 AEGIS 的回包，不是请求。

## 定时触发
- 读取快照/保持关联：<code>rednet.send(id, {cmd="remote_pull"}, "aegis_remote")</code> → 期望 <code>remote_snap</code>。
- 周期触发：<code>rednet.send(AEGIS_ID, {cmd="remote_do", id="keep_run"}, "aegis_remote")</code>。
- 默认间隔 30 秒；命令行可覆盖；AEGIS 只在 IDLE 时接受 <code>remote_do</code>。

## 依赖与边界
- 无线 modem（AEGIS 的 openRemote 会检查 <code>modem.isWireless()</code>，有线不工作）。
- AEGIS 主电脑及其 <code>keep_run</code> 实现不在本仓库；实际应答字段以主电脑版本为准。

## 相关文档

- [README.md](README.md) — 简介、版本与使用步骤
- [SOURCE-MAP.md](SOURCE-MAP.md) — 原始文件与 versions/ 的对应
- [CHANGELOG.md](CHANGELOG.md) — 新旧版本与差异说明

## 来源与声明

- 来源：桌面单文件 <code>keep_trigger.lua</code>（v1.1，9,315 B，2026-10-07），头部为 “KEEP Remote Trigger v1.1”；完整保存在本分支 <code>originals/keep_trigger.lua</code>。
- AEGIS 主电脑及其整合包不在本仓库；按作者说明本程序由 AI 开发。

本文件由归档整理生成，用于说明接口；具体实现以 <code>versions/</code> 与 <code>originals/</code> 中的源码为准。根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。
