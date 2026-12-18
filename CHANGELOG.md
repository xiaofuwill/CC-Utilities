# 变更记录 — 自动分解海龟 — 反复合成分解物品

本分支的版本与 Git 标签一一对应（标签名 = 项目分支名 + 连字符 + 版本名）。以下按<strong>新 → 旧</strong>排列；没有提供说明的版本只依据文件内容与时间排序，不补造历史。

## v2 — 2026-11-07（新版（415 行））

来源 <code>分解海龟/auto-decompose/</code> 与 <code>分解海龟.zip</code>。开机与每 30 秒只向右转一步再转回，并用四侧地标恢复朝向（<code>heading_state</code>）。

- Git 标签：<code>turtle-decompose-v2</code>
- 版本目录：[versions/v2/](versions/v2/)
- 文件：[autocraft.lua](versions/v2/autocraft.lua)、[startup.lua](versions/v2/startup.lua)

## v1 — 2026-11-07（旧版（目录名“分解海龟V3”，306 行））

来源 <code>旧版海龟/分解海龟V3/auto-decompose/</code> 与 <code>旧版海龟/分解海龟V3.zip</code>。开机与每 30 秒整圈转向唤醒邻居。

- Git 标签：<code>turtle-decompose-v1</code>
- 版本目录：[versions/v1/](versions/v1/)
- 文件：[autocraft.lua](versions/v1/autocraft.lua)、[startup.lua](versions/v1/startup.lua)

## 归档说明

所有版本标签都指向本分支的同一个归档提交；版本内容以 <code>versions/</code> 目录为准。原始文件（包括重复副本与 ZIP）在 <code>originals/</code> 中保留。
