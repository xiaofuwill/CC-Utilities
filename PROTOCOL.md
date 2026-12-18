# AEGIS 配方导出数据 factory_recipes.json — 协议与接口说明

**项目分支**：<code>aegis-recipe-data</code>　**版本**：<code>snapshot-2026-09-06</code>

[README.md](README.md) · [CHANGELOG.md](CHANGELOG.md) · [SOURCE-MAP.md](SOURCE-MAP.md) · [NOTICE.md](NOTICE.md) · [LICENSE](LICENSE)

## JSON 顶层结构
| 键 | 类型 | 本份数据 |
| --- | --- | --- |
| <code>exported_at</code> | 数字（Unix 毫秒） | 1788699567551 |
| <code>recipes</code> | 对象：输出物品 ID → 配方对象 | 179 条 |
| <code>alt_recipes</code> | 对象：输出物品 ID → 配方对象数组 | 3 个输出键 |
| <code>fluid_recipes</code> | 对象 | 空 |
| <code>fluid_alt_recipes</code> | 对象 | 空 |
| <code>machine_labels</code> | 对象 | 空 |

## 配方对象字段
| 字段 | 说明 |
| --- | --- |
| <code>machine_name</code> | 导出环境中的机器/海龟名，如 turtle_21 |
| <code>type</code> | 配方类型；本份数据示例为 <code>turtle</code> |
| <code>method</code> | 执行方式；本份数据示例为 <code>turtle</code> |
| <code>output_count</code> | 一次合成的产物数量（如 9 表示压缩/解压类配方） |
| <code>ingredients</code> | 长度 9 的数组，按 3×3 合成网格顺序；空槽为字符串 <code>nil</code> |
| <code>imported</code>（可选） | 部分替代配方带此布尔标记（例如 create:zinc_ingot 的替代配方）；语义由 AEGIS 定义 |

示例（示意，非完整 JSON）：一条配方对象在 <code>recipes["create:hose_pulley"]</code> 下含 <code>machine_name</code>、<code>type</code>、<code>method</code>、<code>output_count</code>、<code>ingredients</code>；空槽用 <code>"nil"</code> 字符串占位。

## 说明
- 键名是物品注册 ID（如 <code>create:hose_pulley</code>、<code>minecraft:sugar</code>）。
- 中英文或其他字符均按 JSON UTF-8 存储；本文件没有 schema 版本号，仅靠字段结构识别。
- AEGIS 主电脑不随本仓库提供；该数据文件的读写协议以 AEGIS 实际实现为准。

## 相关文档

- [README.md](README.md) — 简介、版本与使用步骤
- [SOURCE-MAP.md](SOURCE-MAP.md) — 原始文件与 versions/ 的对应
- [CHANGELOG.md](CHANGELOG.md) — 新旧版本与差异说明

## 来源与声明

- 来源：桌面单文件 <code>factory_recipes.json</code>（45,134 B；<code>exported_at</code> = 1788699567551，文件修改时间 2026-10-31），完整保存在本分支 <code>originals/factory_recipes.json</code>。
- 数据由 AEGIS 导出；按作者说明整个系列均由 AI 开发，本数据文件与整理文档同属该 AI 开发系列。AEGIS 主电脑与整合包不在本仓库。

本文件由归档整理生成，用于说明接口；具体实现以 <code>versions/</code> 与 <code>originals/</code> 中的源码为准。根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。
