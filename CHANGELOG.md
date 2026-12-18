# 变更记录 — AEGIS Schematic Remote — 监视器远程 UI

本分支的版本与 Git 标签一一对应（标签名 = 项目分支名 + 连字符 + 版本名）。以下按<strong>新 → 旧</strong>排列；没有提供说明的版本只依据文件内容与时间排序，不补造历史。

## v2.2.0 — 2026-11-13（ZIP 成员时间）（新版（最新））

桌面 <code>schematic-craft-ui.zip</code>，解压内容为 <code>schematic-craft-ui/startup.lua</code> 与 <code>schematic-craft-ui/schematic_craft_ui.lua</code>（1,645 行）。文件头写 v2.1.0，但代码常量 <code>local VERSION</code> 为 2.2.0；本仓库以代码常量为归档版本号，并保留这一不一致。

- Git 标签：<code>schematic-remote-ui-v2.2.0</code>
- 版本目录：[versions/v2.2.0/](versions/v2.2.0/)
- 文件：[schematic_craft_ui.lua](versions/v2.2.0/schematic_craft_ui.lua)、[startup.lua](versions/v2.2.0/startup.lua)

## v2.0.0 — 2026-09-09（文件时间）（旧版）

桌面单文件 <code>schematic_ui.lua</code>（1,220 行）；头部与 <code>local VERSION</code> 均为 2.0.0。发现使用 rpc/rpcr 方式的 discover；支持 remote_craft、remote_pull、remote_do。

- Git 标签：<code>schematic-remote-ui-v2.0.0</code>
- 版本目录：[versions/v2.0.0/](versions/v2.0.0/)
- 文件：[schematic_ui.lua](versions/v2.0.0/schematic_ui.lua)

## 归档说明

所有版本标签都指向本分支的同一个归档提交；版本内容以 <code>versions/</code> 目录为准。原始文件（包括重复副本与 ZIP）在 <code>originals/</code> 中保留。
