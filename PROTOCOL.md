# Kaleidoscope Tavern Barrel Brew Monitor — 酒桶发酵监控 — 协议与接口说明

**项目分支**：<code>barrel-brew-monitor</code>　**版本**：<code>snapshot-2026-08-24</code>

[README.md](README.md) · [CHANGELOG.md](CHANGELOG.md) · [SOURCE-MAP.md](SOURCE-MAP.md) · [NOTICE.md](NOTICE.md) · [LICENSE](LICENSE)

## 外设与数据源
- <code>peripheral.find("blockReader")</code> 获取 Advanced Peripherals 的方块读取器。
- 每次 <code>blockReader.getBlockData()</code> 返回方块数据表；脚本读取：
  - <code>brew_level</code>：酿造进度/状态。源码用 0 表示 Idle、1–5 表示 Brewing、6 表示 COMPLETE。
  - <code>brew_time</code>：读取但当前监控逻辑未用于输出判断（具体语义由模组定义）。
- 字段缺失/读取失败时关闭红石并 sleep 10 秒。

## 红石输出
- 固定侧：<code>left</code>；<code>redstone.setOutput("left", true/false)</code>。
- Idle、Brewing、无数据或异常：输出 false，并 sleep(10)。
- COMPLETE（level == 6）：输出 true，sleep(1) 后复查。
- 轮询周期：主循环开头 sleep(0.5)，完成后 sleep(1)，其他分支 sleep(10)。

## 完整判定与边界
- 只依据 <code>brew_level == 6</code> 判定完成；不读取/判断 brew_time。
- 没有配置项、没有版本号、没有网络/文件 I/O、没有 monitor 显示。
- 本文件本身是 <code>startup.lua</code>，无配套 startup 包装；如需改为手动运行请自行调整文件名。

## 相关文档

- [README.md](README.md) — 简介、版本与使用步骤
- [SOURCE-MAP.md](SOURCE-MAP.md) — 原始文件与 versions/ 的对应
- [CHANGELOG.md](CHANGELOG.md) — 新旧版本与差异说明

## 来源与声明

- 来源：桌面目录 <code>酒桶监控逻辑/startup.lua</code>（1,628 B，2026-08-24），文件头为 “Kaleidoscope Tavern Barrel Brew Monitor”；完整保存在本分支 <code>originals/酒桶监控逻辑/startup.lua</code>。
- 依赖 Kaleidoscope Tavern 与 Advanced Peripherals 的 blockReader 外设；相关模组不在本仓库。按作者说明本程序由 AI 开发。

本文件由归档整理生成，用于说明接口；具体实现以 <code>versions/</code> 与 <code>originals/</code> 中的源码为准。根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。
