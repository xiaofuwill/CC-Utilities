# 拆潜影盒海龟 — 自动打开并清空潜影盒 — 协议与接口说明

**项目分支**：<code>turtle-shulker-unbox</code>　**版本**：<code>v1</code>、<code>v2</code>、<code>v3</code>

[README.md](README.md) · [CHANGELOG.md](CHANGELOG.md) · [SOURCE-MAP.md](SOURCE-MAP.md) · [NOTICE.md](NOTICE.md) · [LICENSE](LICENSE)

## 方向与流程
| 方向/对象 | 用途 |
| --- | --- |
| <code>top</code> 容器 | 潜影盒来源（<code>suckUp</code>/推入） |
| <code>front</code> 工作位 | 放置、检查、拆开潜影盒；空盒先向下推离 |
| <code>bottom</code> 容器 | 空盒输出（<code>dropDown</code>） |
| 海龟背包 | 暂存潜影盒；需要空出工作位 |

## 状态机（源码实现）
- 前方无潜影盒且背包有空盒：优先把空盒推到下方。
- 前方有潜影盒：读取其内容（本地/游戏 API）；空则 dig、捡起并丢下方；非空则 sleep 15 秒后重试。
- 前方无潜影盒：从上方取一个放到前方；上方无物品则等待 15 秒。
- <code>unbox_state</code> 记录拆盒状态，防止中断后重复/遗漏。

## 检测与朝向
- 源码注释说明 <code>turtle.inspect</code> 只能读取 name/state/tags，不能直接读出容器内容；内物检测实现以源码为准。
- v1：无朝向恢复；整圈唤醒方式见源码。
- v2：单姿态转向唤醒 + 地标朝向恢复。
- v3：开放侧规则 + 侧签名；<code>heading_state</code> 保存朝向；front 是唯一空气/潜影盒侧时直接面向，否则用非前三侧签名（邻接 turtle 归一为 turtle，front 不参与）。
- 无红石暂停；无 rednet 网络协议。

## 相关文档

- [README.md](README.md) — 简介、版本与使用步骤
- [SOURCE-MAP.md](SOURCE-MAP.md) — 原始文件与 versions/ 的对应
- [CHANGELOG.md](CHANGELOG.md) — 新旧版本与差异说明

## 来源与声明

- 来源：桌面 <code>海龟项目汇总/旧版海龟/shulker-unbox/</code>、<code>旧版海龟/拆盒海龟/</code>、<code>拆潜影盒海龟/</code> 及 ZIP；全部原始文件保存在 <code>originals/</code>。
- 按作者说明本程序由 AI 开发；CC:Tweaked 为外部模组。

本文件由归档整理生成，用于说明接口；具体实现以 <code>versions/</code> 与 <code>originals/</code> 中的源码为准。根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。
