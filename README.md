# SmartSorter 物品整理程序

**项目分支**：<code>smart-sorter</code>　**版本（旧 → 新）**：<code>v1.2.1</code>

**发布标签**：<code>smart-sorter-v1.2.1</code>　**原始文件**：<code>originals/</code>　**协议**：[PROTOCOL.md](PROTOCOL.md)

> **AI 开发声明**：根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。

## 简介

SmartSorter 是一个运行在 ComputerCraft / CC:Tweaked 电脑上的独立储物箱整理程序，从 A.E.G.I.S. 整合包的 optStore 逻辑抽出并重写。它按外设顺序把同物品集中到主箱，可压实半组、整种归类、整理箱内顺序，支持红石信号触发与右侧豁免容器。主程序单文件 <code>sort.lua</code>（1,849 行），另带回开机自启脚本与离线测试。

## 版本

| 版本 | 日期 | 定位 |
| --- | --- | --- |
| [<code>v1.2.1</code>](versions/v1.2.1/) | 2026-11-24（文件时间） | 最新版（唯一随资料提供的版本） |

### 版本说明

#### v1.2.1 — 最新版（唯一随资料提供的版本）

- 日期：2026-11-24（文件时间）
- 说明：源码头部与 <code>local VERSION</code> 均为 1.2.1。原 README 记录了 v1.0 → v1.2 → v1.2.1 的功能演进，但本次只提供 v1.2.1 的文件，没有旧版本快照；这里不虚构旧版目录。
- 文件：[sort.lua](versions/v1.2.1/sort.lua)、[startup.lua](versions/v1.2.1/startup.lua)、[README.md](versions/v1.2.1/README.md)、[说明书.md](versions/v1.2.1/说明书.md)、[tests/benchmark.lua](versions/v1.2.1/tests/benchmark.lua)、[tests/demo.lua](versions/v1.2.1/tests/demo.lua)、[tests/harness.lua](versions/v1.2.1/tests/harness.lua)、[tests/mock_cc.lua](versions/v1.2.1/tests/mock_cc.lua)、[tests/startup_spec.lua](versions/v1.2.1/tests/startup_spec.lua)、[tests/stress.lua](versions/v1.2.1/tests/stress.lua)、[tests/run_tests.py](versions/v1.2.1/tests/run_tests.py)、[tests/run_bench.py](versions/v1.2.1/tests/run_bench.py)、[tests/run_demo.py](versions/v1.2.1/tests/run_demo.py)、[tests/run_startup.py](versions/v1.2.1/tests/run_startup.py)、[tests/run_stress.py](versions/v1.2.1/tests/run_stress.py)
- Git 标签：<code>smart-sorter-v1.2.1</code>

## 使用说明

### 安装
- 把 <code>sort.lua</code> 复制为电脑根目录的 <code>sort</code>（CC 程序名不带扩展名；源码启动脚本按程序名 <code>sort</code> 调用）。
- 把 <code>startup.lua</code> 放到启动目录，开机进入 <code>sort watch</code>；也可以用 <code>sort</code> 手动作业。
- 首次使用运行 <code>sort setup</code> 生成 <code>sort_config.lua</code>；仓库未附带生成后的配置文件。
- 原始 <code>README.md</code> 与 <code>说明书.md</code> 已原样收录在 <code>versions/v1.2.1/</code>，接线、参数和排错以它们与源码为准。

### 接线
- 储物容器需要作为 inventory 外设被电脑看到：每箱接有线调制解调器并连网络线到电脑，或紧贴电脑侧面作为同箱 packing。
- 右侧紧贴电脑的容器默认是豁免箱：其中的物品 ID 不会被移动；可用 <code>exempt_side</code> 修改。豁免箱本身不要接入可整理存储网络。
- 红石触发使用 <code>redstone_side</code>（默认 <code>top</code>）；watch 模式等待信号后执行整理。

### 常用命令
~~~text
sort                按 sort_config.lua 的 mode 整理（默认 group）
sort group          pack + group
sort pack           只做箱内半堆合并
sort tidy           pack + group + huddle + tidy
sort watch          等待红石信号后整理，循环；sort watch --once 只执行一次
sort scan           扫描并列出外设/箱子
sort setup          生成 sort_config.lua
sort --dry          只输出计划，不移动物品
sort --no-evict     不把主箱中的异种物品移出
sort --no-huddle    不把整种物品搬往靠前的箱子
sort --yes          不询问确认
sort --verbose      详细输出
sort help           帮助
~~~

### 离线测试
原 README 给出的测试入口需要 Python 3 与 Lua 5.1/5.4：
~~~text
python tests/run_tests.py
python tests/run_bench.py
python tests/run_demo.py
python tests/run_stress.py
python tests/run_startup.py
~~~
测试用 mock 外设模拟 CC 环境；归档环境中没有 Lua 解释器，本次未重新运行。

## 协议与接口

接口、方向、配置/数据文件与消息格式见 [PROTOCOL.md](PROTOCOL.md)。

## 已知限制

- 归档时本机没有 Lua/LuaJIT，未重新运行原始 Lua/Python 测试；原 README 记载 <code>run_tests.py</code> 为 134 个断言（Lua 5.1 与 5.4）、<code>run_startup.py</code> 为 22 个断言，这是原文记载，不是本次验证结果。
- 没有 Minecraft 实机验收记录随资料提供；测试使用 mock 外设。
- 依赖 CC:Tweaked 的 inventory 外设、红石与文件系统；不同箱子模组的外设名、容量与大堆叠行为可能需要调整配置。
- 旧版本（v1.0、v1.2）未随桌面资料提供，因此本分支只有一个版本快照。

## 原始文件与来源

- 来源目录：桌面 <code>仓库整理1.2.1/SmartSorter/</code>（15 个文件），原始路径完整保留在本分支 <code>originals/</code>。
- 源码 README 自述：本程序从 A.E.G.I.S. 整合包 <code>computer/20_storage/20_0_inventory.lua</code> 的 <code>optStore</code>（第 108–226 行）抽出并重写；测试基准中把 A.E.G.I.S. optStore 原样移植进 mock 作为对比。
- A.E.G.I.S. 整合包及其许可证未随本仓库提供，未独立核实。若 A.E.G.I.S. 的条款适用于抽取/重写部分，则以上游条款为准；本仓库整体按 GPL-3.0 发布（见 <code>LICENSE</code>）。

本分支的原始文件按桌面来源路径原样保存在 <code>originals/</code>，逐文件映射见 [SOURCE-MAP.md](SOURCE-MAP.md)，校验值见 [SHA256SUMS.txt](SHA256SUMS.txt)。文件可在 [versions/](versions/) 下直接取用；归档生成的文档与说明不属于原始资料。

## 文档

- [PROTOCOL.md](PROTOCOL.md) — 协议与接口
- [CHANGELOG.md](CHANGELOG.md) — 版本记录与新旧关系
- [SOURCE-MAP.md](SOURCE-MAP.md) — 原始路径与版本文件映射
- [NOTICE.md](NOTICE.md) — 来源、AI 声明与第三方说明
- [LICENSE](LICENSE) — GNU GPL v3

## 许可证

本分支按 GNU General Public License v3.0（GPL-3.0）发布，全文见 [LICENSE](LICENSE)。根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。
