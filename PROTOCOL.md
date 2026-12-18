# 自动合成海龟 — 自学配方系列（木桶版 → E 键版 → 唤醒/上输入） — 协议与接口说明

**项目分支**：<code>turtle-autocraft-learn</code>　**版本**：<code>v1</code>、<code>v3</code>、<code>v3.1</code>、<code>v3.1-up-into-bottom</code>

[README.md](README.md) · [CHANGELOG.md](CHANGELOG.md) · [SOURCE-MAP.md](SOURCE-MAP.md) · [NOTICE.md](NOTICE.md) · [LICENSE](LICENSE)

## 输入方式与按键
- E 键学习（V3 起）：源码优先使用 <code>keys.e</code>，否则以按键码 18/69 回退；<code>TOGGLE_COOLDOWN=0.6</code> 用于忽略按键重复。
- 学习模式：材料放在海龟 3×3 网格（槽位 1,2,3,5,6,7,9,10,11）；再按 E 调用合成并记录；失败不移动物品。
- V1 学习：读取顶部木桶中心 9 格（槽位 4,5,6,13,14,15,22,23,24），由海龟吸取后合成、记录。
- 学习后通过终端提示设置批量上限 1–64（批量上限随配方保存）。

## 容器与输出方向
| 版本 | 输入容器 | 输出容器 | 备注 |
| --- | --- | --- | --- |
| v1 | 前方（<code>front</code>） | 下方（<code>dropDown</code>） | 顶部木桶仅用于学习 |
| v3 | 前方 | 下方 | 无木桶，E 键学习 |
| v3.1 | 前方 | 下方 | 开机/每 30 秒唤醒右侧邻居 |
| v3.1-up-into-bottom | 上方（<code>top</code>，pushItems/suckUp） | 下方 | 其余同 v3.1 |

## 数据与事件
- 配方保存于 <code>recipes.json</code>（按输出物品索引；保存 ingredients/output_count/batch_limit 等字段）。
- 同一输出的新配方覆盖旧配方；材料签名重复的配方会被删除。
- 红石：遍历六个方向的 <code>redstone.getInput</code>；暂停时等待信号消失（并允许红石事件唤醒）。
- 轮询：自动合成循环根据材料是否充足在 1 秒/10 秒之间自适应；批量上限 1–64 控制单次最多处理量。
- 外侧唤醒（V3.1 起）：<code>wakeRight()</code> 对右侧相邻外设调用 <code>isOn()/turnOn()/reboot()/getID()</code>（可用的方法），开机时与每 30 秒执行。
- 无 rednet 网络协议；所有交互使用海龟本地 API 与外设包装。

## 相关文档

- [README.md](README.md) — 简介、版本与使用步骤
- [SOURCE-MAP.md](SOURCE-MAP.md) — 原始文件与 versions/ 的对应
- [CHANGELOG.md](CHANGELOG.md) — 新旧版本与差异说明

## 来源与声明

- 来源：桌面 <code>海龟项目汇总/auto_craft/自学合成海龟/</code>、<code>...V3/</code>、<code>...V3.1/</code>、<code>... up into bottom/</code> 及各 ZIP，加上桌面根目录的重复副本 <code>自学合成海龟V3.1/</code> 与 <code>自学合成海龟 up into bottom.zip</code>；全部原始文件按相对路径保存在本分支 <code>originals/</code>。
- 按作者说明本程序由 AI 开发；Crafty Turtle、CC:Tweaked 为外部模组。

本文件由归档整理生成，用于说明接口；具体实现以 <code>versions/</code> 与 <code>originals/</code> 中的源码为准。根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。
