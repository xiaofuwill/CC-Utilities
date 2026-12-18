# 自动合成海龟 — 双源供料（前方 + 上方） — 协议与接口说明

**项目分支**：<code>turtle-autocraft-dual-source</code>　**版本**：<code>v1</code>、<code>v2</code>

[README.md](README.md) · [CHANGELOG.md](CHANGELOG.md) · [SOURCE-MAP.md](SOURCE-MAP.md) · [NOTICE.md](NOTICE.md) · [LICENSE](LICENSE)

## 方向
| 方向/对象 | 用途 |
| --- | --- |
| <code>front</code> 容器 | 取料源 1 |
| <code>top</code> 容器 | 取料源 2 |
| 海龟自身 3×3 网格 | 学习配方（按 E 合成一次） |
| <code>bottom</code> 容器 | 产物输出 |
| 任意面红石 | 暂停/恢复（完成当前合成后休眠；唤醒扫描继续） |

## 配方与来源标记
- 学习：按 <code>E</code> 进入学习流程，材料放在海龟自身 3×3，再按 E 合成并记录；学习后询问批量上限 1–64。
- 来源探测：学习成功后从 <code>front</code> 与 <code>top</code> 各取 1 个物品读取 ID（<code>PROBE_SLOT</code> 对应 front=13、top=14），自动标记材料来源；同一材料的来源标记保存在 <code>recipes.json</code>。
- 自动取料：源不足时换到另一容器；尝试顺序由源码实现，产物向下输出。

## 朝向与唤醒
- 旧版 v1：开机对右侧相邻邻居执行唤醒（对可用的 <code>isOn/turnOn</code> 等方法）。
- 新版 v2：开机与每 30 秒执行一次整圈旋转唤醒扫描（<code>wakeRotating</code>，<code>WAKE_EVERY=30</code>）；因转向扫描中途重启可能导致朝向错误，程序把前方容器方块记录到 <code>front_marker</code> 文件，开机后按方块名重新寻找并转回前方。
- 红石暂停期间 v2 仍继续唤醒扫描。

## 轮询与红石
- 任意面 <code>redstone.getInput</code> 有信号时暂停（当前合成结束后等待信号消失）；轮询间隔 1 秒/10 秒自适应。
- 批量上限 1–64 由学习后终端输入设定，保存在配方中。

## 文件
| 文件 | 说明 |
| --- | --- |
| <code>recipes.json</code> | 已保存配方（材料、来源标记、批量上限）；同输出覆盖、同签名删除 |
| <code>front_marker</code> | 新版记录前方容器方块名，用于开机恢复朝向 |

## 相关文档

- [README.md](README.md) — 简介、版本与使用步骤
- [SOURCE-MAP.md](SOURCE-MAP.md) — 原始文件与 versions/ 的对应
- [CHANGELOG.md](CHANGELOG.md) — 新旧版本与差异说明

## 来源与声明

- 来源：桌面 <code>海龟项目汇总/</code> 下 <code>auto_craft/dual-source-autocraft/</code>、<code>旧版海龟/俩物品合成海龟/</code>、<code>dual-source-autocraft/</code> 及对应 ZIP；完整原始文件保存在 <code>originals/</code>。
- 按作者说明本程序由 AI 开发；Crafty Turtle、CC:Tweaked 为外部模组。

本文件由归档整理生成，用于说明接口；具体实现以 <code>versions/</code> 与 <code>originals/</code> 中的源码为准。根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。
