# 自动合成主控电脑 — Advanced Computer 控制端 — 协议与接口说明

**项目分支**：<code>turtle-autocraft-controller</code>　**版本**：<code>snapshot-2026-08-10</code>

[README.md](README.md) · [CHANGELOG.md](CHANGELOG.md) · [SOURCE-MAP.md](SOURCE-MAP.md) · [NOTICE.md](NOTICE.md) · [LICENSE](LICENSE)

## 外设与网络
- 通过 ComputerCraft 外设网络访问设备：<code>peripheral.getNames()</code> 遍历，按名称/类型识别海龟与容器；
  配置文件中保存找到的 turtle、barrel、chest 外设名。
- 源码未使用 rednet 消息；控制距离受有线网络/外设连接限制。
- 海龟操作由外设方法完成（物品转移与查询）；主控不直接执行 <code>turtle.craft</code>，只等待海龟网格产生非网格槽产物。

## 文件格式
| 文件 | 内容 |
| --- | --- |
| <code>autocraft_config.json</code> | 自动探测后保存的外设配置（turtle/barrel/chest 等名称） |
| <code>recipe.json</code> | 唯一保存的配方（材料与输出）；新学习的配方覆盖旧配方 |

- 启动时若没有配置文件会自动探测外设；也有探测失败提示（找不到海龟/箱子时检查有线调制解调器）。

## 行为
- 学习：读取木桶中心 9 格物品，经网络移入海龟的 3×3 网格，触发/等待合成，读取产物并记录配方，然后回收产物到下方容器。
- 自动合成：按配方向网格槽推入材料，等待产物；每轮最多 <code>MAX_STACK=64</code> 批。
- 红石：检查六个方向（<code>rs.getInput</code>），存在信号时等待；每轮根据材料是否充足自适应 1 秒/10 秒间隔。
- 开机自启 + 崩溃后 while-pcall 重启。
- 仅使用 CC 外设/物品 API 与 JSON 序列化（<code>textutils.serializeJSON</code>/<code>unserializeJSON</code>）；无第三方模组的专用网络协议。

## 相关文档

- [README.md](README.md) — 简介、版本与使用步骤
- [SOURCE-MAP.md](SOURCE-MAP.md) — 原始文件与 versions/ 的对应
- [CHANGELOG.md](CHANGELOG.md) — 新旧版本与差异说明

## 来源与声明

- 来源：桌面 <code>海龟项目汇总/auto_craft/电脑/startup.lua</code>（2026-08-10），完整保存在本分支 <code>originals/海龟项目汇总/auto_craft/电脑/startup.lua</code>。
- 按作者说明本程序由 AI 开发；主控头部说明它通过网络控制 Crafty Turtle。Crafty Turtle、CC:Tweaked 为外部模组。

本文件由归档整理生成，用于说明接口；具体实现以 <code>versions/</code> 与 <code>originals/</code> 中的源码为准。根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。
