# 方块放置海龟 — 每秒在面前放置一个方块（place1.1） — 协议与接口说明

**项目分支**：<code>turtle-place-block</code>　**版本**：<code>v1.1</code>

[README.md](README.md) · [CHANGELOG.md](CHANGELOG.md) · [SOURCE-MAP.md](SOURCE-MAP.md) · [NOTICE.md](NOTICE.md) · [LICENSE](LICENSE)

## 行为
- 常量/流程：20 行左右，一个无限循环，每轮检查背包槽位（1–16），找到有物品的槽后调用 <code>turtle.place()</code>；随后等待 1 秒。
- 使用 CC:Tweaked 的 <code>turtle.place()</code> 与背包 API；无网络、无配方。
- 放置位置是海龟当前<strong>前方</strong>；不检查前方方块是否可替换，失败由 turtle.place 返回 false。

## 相关文档

- [README.md](README.md) — 简介、版本与使用步骤
- [SOURCE-MAP.md](SOURCE-MAP.md) — 原始文件与 versions/ 的对应
- [CHANGELOG.md](CHANGELOG.md) — 新旧版本与差异说明

## 来源与声明

- 来源：桌面 <code>海龟项目汇总/place1.1.lua</code>（2026-11-04 23:03）；原始文件保存在 <code>originals/</code>。
- 按作者说明本程序由 AI 开发；CC:Tweaked 为外部模组。

本文件由归档整理生成，用于说明接口；具体实现以 <code>versions/</code> 与 <code>originals/</code> 中的源码为准。根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。
