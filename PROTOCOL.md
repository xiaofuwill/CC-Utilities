# 自动合成海龟 — 木桶学习配方（单源） — 协议与接口说明

**项目分支**：<code>turtle-autocraft-barrel</code>　**版本**：<code>v1</code>、<code>v2</code>

[README.md](README.md) · [CHANGELOG.md](CHANGELOG.md) · [SOURCE-MAP.md](SOURCE-MAP.md) · [NOTICE.md](NOTICE.md) · [LICENSE](LICENSE)

## 设备与方向
| 方向/对象 | 用途 |
| --- | --- |
| <code>front</code> 容器 | 自动合成时取料 |
| 顶部木桶中心 9 格 | 学习配方时放材料；源码使用 27 格木桶中心槽位 (4,5,6,13,14,15,22,23,24) |
| <code>bottom</code> 容器 | 产物输出（<code>dropDown</code>） |
| 海龟自身 3×3 网格槽 | 合成网格，槽位 1,2,3,5,6,7,9,10,11 |
| 任意面红石输入 | 有信号时暂停（等当前合成结束），信号消失后恢复 |

## 数据文件 recipes.json
- 保存学习到的配方（按输出物品索引），并以材料签名去重。
- 新配方覆盖相同输出的旧配方；重复材料签名会被删除。
- 批量上限由学习后的交互输入决定（1–64）；具体字段名以源码为准。

## 轮询与事件
- 主循环根据材料是否充足切换 1 秒/10 秒轮询；使用 <code>os.pullEvent("redstone")</code> 在暂停时等待信号变化（源码还使用 sleep 唤醒）。
- 红石检查遍历六个方向：front/back/left/right/top/bottom。
- 依赖 CC:Tweaked 的 turtle 合成/物品 API；<code>turtle.craft(batch)</code> 执行合成，<code>turtle.drop</code>/<code>turtle.dropDown</code> 处理输出与残余。
- 需要 Crafty Turtle；额外模组未在源码中声明（除 turtle API 外的有限命名）。

## 相关文档

- [README.md](README.md) — 简介、版本与使用步骤
- [SOURCE-MAP.md](SOURCE-MAP.md) — 原始文件与 versions/ 的对应
- [CHANGELOG.md](CHANGELOG.md) — 新旧版本与差异说明

## 来源与声明

- 来源：桌面 <code>海龟项目汇总/auto_craft/autocraft.lua</code>、<code>auto_craft/startup.lua</code>、<code>auto_craft/学习配方海龟/</code>、<code>auto_craft/学习配方海龟.zip</code>，以及根目录 <code>autocraft.lua</code>；全部原始文件保存在本分支 <code>originals/</code>。
- 按作者说明本程序由 AI 开发；Crafty Turtle 与 ComputerCraft/CC:Tweaked 为外部模组。

本文件由归档整理生成，用于说明接口；具体实现以 <code>versions/</code> 与 <code>originals/</code> 中的源码为准。根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。
