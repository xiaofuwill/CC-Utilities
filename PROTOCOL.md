# 氧化铜采集海龟 — 斑驳/锈蚀/完全氧化三阶段变体 — 协议与接口说明

**项目分支**：<code>turtle-copper-miner</code>　**版本**：<code>stage1-mottled</code>、<code>stage2-weathered</code>、<code>stage3-oxidized</code>

[README.md](README.md) · [CHANGELOG.md](CHANGELOG.md) · [SOURCE-MAP.md](SOURCE-MAP.md) · [NOTICE.md](NOTICE.md) · [LICENSE](LICENSE)

## 方向与方块
| 方向/对象 | 用途 |
| --- | --- |
| <code>top</code> 容器 | 铜块来源（每次取 1 块） |
| <code>front</code> 工作位 | 放置未氧化铜块并等待氧化；达阶段后 dig、捡起 |
| <code>bottom</code> 容器 | 成品输出（<code>dropDown</code>） |
| 任意面红石 | 有信号暂停，消失恢复 |

## 阶段与识别
- 阶段由 <code>STAGE</code> 常量控制（斑驳=1，锈蚀=2，完全氧化=3）。<code>STAGE_NAMES</code> 列出可识别方块名：
  <code>minecraft:exposed_copper</code>、<code>minecraft:weathered_copper</code>、<code>minecraft:oxidized_copper</code> 及其涂蜡/铜块变体（以源码列表为准）。
- 用 <code>turtle.inspect</code> 读取前方方块名；当名称对应阶段 >= <code>STAGE</code> 时采集；阶段不足时等待。
- <code>ALSO_WAXED</code> 默认关闭，不采集涂蜡铜；开启后按源码列表识别涂蜡变体。

## 状态与等待
- 常量包括 <code>SUPPLY_SLEEP</code>、<code>FULL_SLEEP</code>、<code>REDSTONE_SLEEP</code> 等，分别用于无料、下方满/背包满与红石暂停的等待轮询。
- 不需转向、无需燃料；没有配方或持久化配置（除 startup 与程序名外）。
- 无 rednet/网络协议；无朝向状态文件。

## 相关文档

- [README.md](README.md) — 简介、版本与使用步骤
- [SOURCE-MAP.md](SOURCE-MAP.md) — 原始文件与 versions/ 的对应
- [CHANGELOG.md](CHANGELOG.md) — 新旧版本与差异说明

## 来源与声明

- 来源：桌面 <code>海龟项目汇总/氧化铜海龟/</code> 下的三个变体目录与 <code>氧化铜海龟.zip</code>；全部原始文件保存在 <code>originals/</code>。
- 按作者说明本程序由 AI 开发；CC:Tweaked 为外部模组。

本文件由归档整理生成，用于说明接口；具体实现以 <code>versions/</code> 与 <code>originals/</code> 中的源码为准。根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。
