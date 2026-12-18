# 前方拾取海龟 — 拾取前方掉落物并向下传送 — 协议与接口说明

**项目分支**：<code>turtle-front-pickup</code>　**版本**：<code>snapshot-2026-11-17</code>

[README.md](README.md) · [CHANGELOG.md](CHANGELOG.md) · [SOURCE-MAP.md](SOURCE-MAP.md) · [NOTICE.md](NOTICE.md) · [LICENSE](LICENSE)

## 方向与接口
| 方向 | 用途 |
| --- | --- |
| <code>front</code> | <code>turtle.suck(64)</code> 拾取掉落物 |
| <code>bottom</code> | <code>turtle.dropDown(64)</code> 送出物品 |
| 背包 | 暂存物品；满时由源码等待重试 |

## 循环
- 常量：<code>IDLE_SLEEP=0.5</code>（空闲等待）、<code>FULL_SLEEP=10</code>（背包满/无法放下时等待）。
- 主循环先 <code>turtle.suck(64)</code>，再把背包物品分批 <code>dropDown(64)</code>，空闲则 sleep 0.5 秒。
- 无红石输入、无移动/转向、无持久化状态文件；无网络协议。
- startup.lua 在 pickup 退出后等待 3 秒再重新运行（源码包装循环）。

## 相关文档

- [README.md](README.md) — 简介、版本与使用步骤
- [SOURCE-MAP.md](SOURCE-MAP.md) — 原始文件与 versions/ 的对应
- [CHANGELOG.md](CHANGELOG.md) — 新旧版本与差异说明

## 来源与声明

- 来源：桌面 <code>海龟项目汇总/前方拾取海龟/</code> 与 <code>前方拾取海龟.zip</code>；原始文件保存在 <code>originals/</code>。
- 按作者说明本程序由 AI 开发；CC:Tweaked 为外部模组。

本文件由归档整理生成，用于说明接口；具体实现以 <code>versions/</code> 与 <code>originals/</code> 中的源码为准。根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。
