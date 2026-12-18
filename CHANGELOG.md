# 变更记录 — 切石机过滤海龟 — 创建机械锯过滤槽

本分支的版本与 Git 标签一一对应（标签名 = 项目分支名 + 连字符 + 版本名）。以下按<strong>新 → 旧</strong>排列；没有提供说明的版本只依据文件内容与时间排序，不补造历史。

## v3 — 2026-11-07（最新版（504 行））

来源 <code>切石机海龟/saw-filter/</code> 与 <code>切石机海龟.zip</code>。改为单步唤醒 + 朝向状态（<code>heading_state</code>）与锚点方块（<code>ANCHOR_BLOCKS</code>）恢复朝向，<code>ANCHOR_STEP</code> 可配置 0..3。仍无红石暂停。

- Git 标签：<code>turtle-saw-filter-v3</code>
- 版本目录：[versions/v3/](versions/v3/)
- 文件：[sawfilter.lua](versions/v3/sawfilter.lua)、[startup.lua](versions/v3/startup.lua)

## v2 — 2026-11-05（第二版（401 行））

来源 <code>旧版海龟/切石机海龟/切石机过滤海龟V1/</code>、重复副本 <code>切石机海龟1.00/切石机过滤海龟V1/</code> 及两个 ZIP。相对 v1 仅新增 <code>CLEAR_SETTLE=1.0</code>（清空后等待 1 秒）。

- Git 标签：<code>turtle-saw-filter-v2</code>
- 版本目录：[versions/v2/](versions/v2/)
- 文件：[sawfilter.lua](versions/v2/sawfilter.lua)、[startup.lua](versions/v2/startup.lua)

## v1 — 2026-11-05（旧版（398 行））

来源 <code>旧版海龟/切石机海龟/saw-filter/saw-filter/</code>。无红石暂停；开机与每 30 秒整圈唤醒邻居。

- Git 标签：<code>turtle-saw-filter-v1</code>
- 版本目录：[versions/v1/](versions/v1/)
- 文件：[sawfilter.lua](versions/v1/sawfilter.lua)、[startup.lua](versions/v1/startup.lua)

## 归档说明

所有版本标签都指向本分支的同一个归档提交；版本内容以 <code>versions/</code> 目录为准。原始文件（包括重复副本与 ZIP）在 <code>originals/</code> 中保留。
