# 变更记录 — 自动合成海龟 — 双源供料（前方 + 上方）

本分支的版本与 Git 标签一一对应（标签名 = 项目分支名 + 连字符 + 版本名）。以下按<strong>新 → 旧</strong>排列；没有提供说明的版本只依据文件内容与时间排序，不补造历史。

## v2 — 2026-11-12（新版（957 行））

来源 <code>dual-source-autocraft/dual-source-autocraft/</code> 与 <code>dual-source-autocraft.zip</code>。相对旧版：开机与每 30 秒整圈唤醒邻居扫描；<code>front_marker</code> 记录前方容器方块并在每次开机恢复朝向；红石暂停期间仍继续唤醒扫描。

- Git 标签：<code>turtle-autocraft-dual-source-v2</code>
- 版本目录：[versions/v2/](versions/v2/)
- 文件：[autocraft.lua](versions/v2/autocraft.lua)、[startup.lua](versions/v2/startup.lua)

## v1 — 2026-11-04（旧版（812 行））

来源 <code>auto_craft/dual-source-autocraft/dual-source-autocraft/</code>、<code>auto_craft/dual-source-autocraft.zip</code>、<code>旧版海龟/俩物品合成海龟/dual-source-autocraft/</code> 与 <code>旧版海龟/俩物品合成海龟.zip</code>（后两组为原目录/压缩包副本）。

- Git 标签：<code>turtle-autocraft-dual-source-v1</code>
- 版本目录：[versions/v1/](versions/v1/)
- 文件：[autocraft.lua](versions/v1/autocraft.lua)、[startup.lua](versions/v1/startup.lua)

## 归档说明

所有版本标签都指向本分支的同一个归档提交；版本内容以 <code>versions/</code> 目录为准。原始文件（包括重复副本与 ZIP）在 <code>originals/</code> 中保留。
