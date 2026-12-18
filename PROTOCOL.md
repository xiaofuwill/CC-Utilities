# 切石机过滤海龟 — 创建机械锯过滤槽 — 协议与接口说明

**项目分支**：<code>turtle-saw-filter</code>　**版本**：<code>v1</code>、<code>v2</code>、<code>v3</code>

[README.md](README.md) · [CHANGELOG.md](CHANGELOG.md) · [SOURCE-MAP.md](SOURCE-MAP.md) · [NOTICE.md](NOTICE.md) · [LICENSE](LICENSE)

## 方向与方块
| 方向/对象 | 用途 |
| --- | --- |
| <code>top</code> 容器 | 待过滤物品来源与退回处 |
| <code>front</code> Create 机械锯过滤槽 | 只放入 1 个物品 |
| 海龟背包槽 | 暂存待分配物品；寻找 count==1 的槽 |
| 地标方块 | 新版用于识别朝向（<code>ANCHOR_BLOCKS={minecraft:barrel, create:mechanical_saw}</code>） |

## 主循环
1. 检测红石/朝向状态（v3 读取朝向状态并恢复）。
2. 若处于清空中断，先按状态把背包全部 <code>pushUp</code> 到上方容器，直到清空（中断后再次进入时按状态文件恢复）。
3. 等待直到上方容器为空，再从上方取物到背包。
4. 找 <code>count == 1</code> 的槽，将其放到前方过滤槽（<code>place</code> 失败被有意忽略）。
5. 其余物品在上方容器仍为空的前提下全部 <code>pushUp</code>。
6. 上方容器空/背包空/上方非空等情况分别 sleep 10 秒后重试。

## 状态与朝向
- 中断/清空状态保存在状态文件（最新版及清除流程使用），避免半清空状态丢失。
- 新版 v3：<code>HEADING_FILE=heading_state</code>；<code>ANCHOR_STEP</code> 可设 0..3；<code>saveAnchorStep/loadAnchorStep</code> 维护朝向。
  开机与每 30 秒只向右一步再恢复，不再整圈旋转。
- 无红石暂停；无 rednet/网络协议。

## 版本差异
- v1：398 行，整圈转向唤醒，无 <code>CLEAR_SETTLE</code>。
- v2：401 行，新增 <code>CLEAR_SETTLE=1.0</code>（+3 行），其余与 v1 相同。第二版在桌面被标为 “切石机过滤海龟V1/切石机海龟1.00”，只是资料命名，不代表最新。
- v3：504 行，单步唤醒 + 朝向恢复 + 锚点配置。

## 相关文档

- [README.md](README.md) — 简介、版本与使用步骤
- [SOURCE-MAP.md](SOURCE-MAP.md) — 原始文件与 versions/ 的对应
- [CHANGELOG.md](CHANGELOG.md) — 新旧版本与差异说明

## 来源与声明

- 来源：桌面 <code>海龟项目汇总/旧版海龟/切石机海龟/</code> 与 <code>切石机海龟/</code> 下各版本目录及 ZIP；完整原始文件保存在 <code>originals/</code>。
- 按作者说明本程序由 AI 开发；Create、CC:Tweaked 为外部模组。

本文件由归档整理生成，用于说明接口；具体实现以 <code>versions/</code> 与 <code>originals/</code> 中的源码为准。根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。
