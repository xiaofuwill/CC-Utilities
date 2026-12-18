# inspectPackage — Create 包裹 NBT 检视器 — 协议与接口说明

**项目分支**：<code>create-package-inspector</code>　**版本**：<code>snapshot-2026-08-30</code>

[README.md](README.md) · [CHANGELOG.md](CHANGELOG.md) · [SOURCE-MAP.md](SOURCE-MAP.md) · [NOTICE.md](NOTICE.md) · [LICENSE](LICENSE)

## 命令行
~~~text
inspectPackage [side] [slot]
inspectPackage left 1
~~~
默认参数：<code>side="left"</code>、<code>slot=1</code>。参数数量不符时按源码提示。

## 外设接口
- <code>peripheral.wrap(side)</code> 取外设；验证其有 <code>list</code> 方法（否则报 not an inventory）。
- <code>inv.list()</code> 取槽位表，<code>inv.getItemDetail(slot)</code> 取物品详情（CC:Tweaked 1.99+ / 新版 Create 兼容格式可能不同）。
- 递归遍历所有嵌套表，按键值缩进打印；对 Create 包裹，在 NBT 中查找 <code>address</code> 字段路径并输出。
- 不写入 NBT、不发送 rednet、不使用红石。

## 代码结构
- 单文件，程序入口直接解析参数并打印；没有配置文件、没有持久化文件、没有版本常量。
- 信号：NBT 表可能很大或包含深层嵌套，源码以递归/缩进方式显示；遇到非表值以 tostring 打印。

## 相关文档

- [README.md](README.md) — 简介、版本与使用步骤
- [SOURCE-MAP.md](SOURCE-MAP.md) — 原始文件与 versions/ 的对应
- [CHANGELOG.md](CHANGELOG.md) — 新旧版本与差异说明

## 来源与声明

- 来源：桌面单文件 <code>inspectPackage.lua</code>（4,201 B，2026-08-30）；完整保存在本分支 <code>originals/inspectPackage.lua</code>。
- 面向 Create 的包裹物品 NBT；Create 模组不在本仓库。按作者说明本程序由 AI 开发。

本文件由归档整理生成，用于说明接口；具体实现以 <code>versions/</code> 与 <code>originals/</code> 中的源码为准。根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。
