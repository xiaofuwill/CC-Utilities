# Player Tracker — 口袋电脑玩家追踪器 — 协议与接口说明

**项目分支**：<code>player-tracker</code>　**版本**：<code>snapshot-2026-08-30</code>

[README.md](README.md) · [CHANGELOG.md](CHANGELOG.md) · [SOURCE-MAP.md](SOURCE-MAP.md) · [NOTICE.md](NOTICE.md) · [LICENSE](LICENSE)

## 配置
- 文件：<code>/ptrack.cfg</code>（电脑根目录）。
- 格式：纯文本，一个玩家名；读取时去除首尾空白（以源码为准）。
- 作用：作为方向箭头的“我”的参照位置。
- 刷新间隔：<code>REFRESH = 1.0</code> 秒（源码常量）。

## 外设与服务端
- 通过 <code>playerDetector</code> 外设读取玩家数据（Advanced Peripherals）。
- 需要 Advanced Peripherals 服务端配置允许跨维度/足够距离：<code>playerDetMultiDimensional=true</code>、<code>playerDetMaxRange=-1</code>。
- 具体调用的 AP 方法（如玩家列表、坐标、朝向）以源码为准；本工具只读显示，不写回数据。

## 界面
- 玩家搜索、坐标显示与方向/距离提示；本工具是运行在口袋电脑上的终端界面，无外部网络协议、无红石输出、无历史日志。

## 相关文档

- [README.md](README.md) — 简介、版本与使用步骤
- [SOURCE-MAP.md](SOURCE-MAP.md) — 原始文件与 versions/ 的对应
- [CHANGELOG.md](CHANGELOG.md) — 新旧版本与差异说明

## 来源与声明

- 来源：桌面单文件 <code>ptrack.lua</code>（18,366 B，2026-08-30），头部标题为 “Player Tracker for ComputerCraft Pocket Computers”；完整保存在本分支 <code>originals/ptrack.lua</code>。
- 按作者说明本程序由 AI 开发。依赖 Advanced Peripherals 的 playerDetector，该模组不在本仓库。

本文件由归档整理生成，用于说明接口；具体实现以 <code>versions/</code> 与 <code>originals/</code> 中的源码为准。根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。
