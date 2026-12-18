# SmartSorter 物品整理程序 — 协议与接口说明

**项目分支**：<code>smart-sorter</code>　**版本**：<code>v1.2.1</code>

[README.md](README.md) · [CHANGELOG.md](CHANGELOG.md) · [SOURCE-MAP.md](SOURCE-MAP.md) · [NOTICE.md](NOTICE.md) · [LICENSE](LICENSE)

## 命令行接口
<code>sort</code> 主程序解析以下命令与选项（源码 Usage）：
| 命令/选项 | 作用 |
| --- | --- |
| <code>sort</code> | 按配置文件的 mode 运行，mode 默认 group |
| <code>sort group</code> | pack + group |
| <code>sort pack</code> | 只做 pack |
| <code>sort tidy</code> | pack + group + huddle + tidy |
| <code>sort watch</code> / <code>sort watch --once</code> | 等待红石信号后整理；循环或只执行一次 |
| <code>sort scan</code> | 扫描存储与布局 |
| <code>sort setup</code> | 生成 sort_config.lua |
| <code>sort --dry</code> | 计划模式，不实际移动 |
| <code>sort --no-evict</code> | 禁止为腾出主箱而移走异种物品 |
| <code>sort --no-huddle</code> | 禁止整种搬往较前的箱子 |
| <code>sort --yes</code> / <code>-y</code> | 不询问确认（startup.lua 使用 --yes） |
| <code>sort --verbose</code>、<code>sort help</code> | 详细输出与帮助 |

## sort_config.lua
由 <code>sort setup</code> 生成并由程序加载的 Lua 表。已知键与默认值：
| 键 | 默认 | 含义 |
| --- | --- | --- |
| <code>storages</code> | 空（自动检测全部 inventory 外设） | 参与整理的存储外设名单 |
| <code>exclude</code> | 空 | 跳过、不作为存储的外设 |
| <code>mode</code> | <code>group</code> | 默认模式 |
| <code>evict</code> | <code>true</code> | 主箱被异种物品占满时是否先将它们移出 |
| <code>huddle</code> | <code>true</code> | 是否把整种物品汇聚到靠前的箱子 |
| <code>exempt_side</code> | <code>right</code> | 豁免容器所在侧；<code>false</code> 禁用 |
| <code>redstone_side</code> | <code>top</code> | 红石输入侧 |
| <code>exempt</code> | 空 | 豁免的物品 ID 列表 |

## 状态与算法
- 外设顺序按名称排序（例如 chest_2 在 chest_10 之前）。存储箱必须是 inventory 外设。
- 阶段：<code>pack</code> 合并箱内半堆；<code>group</code> 把同物品集中到主箱（必要时 evict）；<code>huddle</code> 将整种物品搬往编号靠前的箱子（默认开启）；<code>tidy</code> 仅在 tidy 模式运行，整理箱内顺序与字母序。
- 多 pass 直到一轮没有移动；同一状态下再次运行不移动物品（幂等）。
- 稳定主箱与堆叠大小的状态写入 <code>sort_homes.lua</code>。
- 红石：<code>sort watch</code> 等待配置侧的红石信号；信号到来触发一次整理。<code>startup.lua</code> 使用 mode=watch、参数 --yes，退出后延迟 10 秒重启。
- 启动脚本在缺少 <code>sort</code> 或 <code>sort_config.lua</code> 时给出提示且不进入整理循环；支持 <code>_G.STARTUP_NO_MAIN</code> 供测试加载。

## 相关文档

- [README.md](README.md) — 简介、版本与使用步骤
- [SOURCE-MAP.md](SOURCE-MAP.md) — 原始文件与 versions/ 的对应
- [CHANGELOG.md](CHANGELOG.md) — 新旧版本与差异说明

## 来源与声明

- 来源目录：桌面 <code>仓库整理1.2.1/SmartSorter/</code>（15 个文件），原始路径完整保留在本分支 <code>originals/</code>。
- 源码 README 自述：本程序从 A.E.G.I.S. 整合包 <code>computer/20_storage/20_0_inventory.lua</code> 的 <code>optStore</code>（第 108–226 行）抽出并重写；测试基准中把 A.E.G.I.S. optStore 原样移植进 mock 作为对比。
- A.E.G.I.S. 整合包及其许可证未随本仓库提供，未独立核实。若 A.E.G.I.S. 的条款适用于抽取/重写部分，则以上游条款为准；本仓库整体按 GPL-3.0 发布（见 <code>LICENSE</code>）。

本文件由归档整理生成，用于说明接口；具体实现以 <code>versions/</code> 与 <code>originals/</code> 中的源码为准。根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。
