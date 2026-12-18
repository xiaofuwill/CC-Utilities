# 物品收集海龟 — 上方吸物并送入前方容器 — 协议与接口说明

**项目分支**：<code>turtle-item-collector</code>　**版本**：<code>snapshot-2026-11-06</code>

[README.md](README.md) · [CHANGELOG.md](CHANGELOG.md) · [SOURCE-MAP.md](SOURCE-MAP.md) · [NOTICE.md](NOTICE.md) · [LICENSE](LICENSE)

## 方向与接口
| 方向 | 用途 |
| --- | --- |
| <code>top</code> | <code>turtle.suckUp()</code> 收集掉落物 |
| <code>front</code> | <code>turtle.drop()</code> 把背包物品送入容器；<code>peripheral.wrap("front")</code> 用于判断/读取前方容器 |

## 循环
- 常量：<code>POLL_IDLE=0.5</code>、<code>POLL_RETRY=5</code>、<code>SUCK_TRIES=32</code>。
- 每轮可多次 <code>suckUp</code>（最多 SUCK_TRIES 次）直到不再有物品，再把背包内所有物品 <code>drop</code> 到前方。
- 没有收集到物品时按 <code>POLL_IDLE</code> 等待；前方容器不可用或丢弃失败时按 <code>POLL_RETRY</code> 等待重试。
- 无红石输入、无 rednet 网络协议、无持久化状态文件。启动脚本仅执行 <code>shell.run("collector")</code>。

## 相关文档

- [README.md](README.md) — 简介、版本与使用步骤
- [SOURCE-MAP.md](SOURCE-MAP.md) — 原始文件与 versions/ 的对应
- [CHANGELOG.md](CHANGELOG.md) — 新旧版本与差异说明

## 来源与声明

- 来源：桌面 <code>海龟项目汇总/item-collector/</code>、<code>上方吸物海龟/</code> 及 ZIP；全部原始文件保存在 <code>originals/</code>。
- 按作者说明本程序由 AI 开发；CC:Tweaked 为外部模组。

本文件由归档整理生成，用于说明接口；具体实现以 <code>versions/</code> 与 <code>originals/</code> 中的源码为准。根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。
