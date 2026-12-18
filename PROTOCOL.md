# 自动分解海龟 — 反复合成分解物品 — 协议与接口说明

**项目分支**：<code>turtle-decompose</code>　**版本**：<code>v1</code>、<code>v2</code>

[README.md](README.md) · [CHANGELOG.md](CHANGELOG.md) · [SOURCE-MAP.md](SOURCE-MAP.md) · [NOTICE.md](NOTICE.md) · [LICENSE](LICENSE)

## 方向与接口
| 方向/对象 | 用途 |
| --- | --- |
| <code>top</code> 容器 | 取待分解物品（从上方吸取/推入槽 1） |
| <code>bottom</code> 容器 | 输出被分解出的产物（非原物品） |
| 海龟自身物品槽 | 保留尚未分解完的原物品；按 ID 计数 |
| 任意面红石 | 暂停/恢复 |

## 合成与分解
- 头部注释写 <code>turtle.craft(16)</code>，实际常量 <code>CRAFT_CHUNK = 64</code>，每轮调用 <code>turtle.craft(CRAFT_CHUNK)</code>；每轮最多 <code>MAX_PASSES = 16</code> 次 craft。
- 只保留“原料物品 ID”的剩余数量；新出现的其它物品（产物）向下丢弃；当原料耗尽后继续取下一组。
- 无配方保存文件；机制依赖配方本身可以用 turtle.craft 分解。

## 朝向与唤醒
- 旧版：开机后完整旋转一圈寻找并唤醒邻居，每 30 秒重复。
- 新版：只转向一步唤醒，再用四侧地标方块（记录在 <code>heading_state</code>）恢复原始朝向，避免整圈旋转。
- 移动/转向不消耗燃料（海龟转向不计燃料）；本程序不移动位置。

## 红石与等待
- 任意面 <code>redstone.getInput</code> 检查；有信号时在安全点中断本轮并等待，信号消失恢复。
- 库存满、上方无物品、无法放置等情况按源码使用 sleep 等待重试。

## 相关文档

- [README.md](README.md) — 简介、版本与使用步骤
- [SOURCE-MAP.md](SOURCE-MAP.md) — 原始文件与 versions/ 的对应
- [CHANGELOG.md](CHANGELOG.md) — 新旧版本与差异说明

## 来源与声明

- 来源：桌面 <code>海龟项目汇总/旧版海龟/分解海龟V3/</code>、<code>分解海龟/</code> 与对应 ZIP；完整原始文件保存在 <code>originals/</code>。
- 按作者说明本程序由 AI 开发；Crafty Turtle、CC:Tweaked 为外部模组。

本文件由归档整理生成，用于说明接口；具体实现以 <code>versions/</code> 与 <code>originals/</code> 中的源码为准。根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。
