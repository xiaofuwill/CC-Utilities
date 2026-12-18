# 变更记录 — 自动合成海龟 — 自学配方系列（木桶版 → E 键版 → 唤醒/上输入）

本分支的版本与 Git 标签一一对应（标签名 = 项目分支名 + 连字符 + 版本名）。以下按<strong>新 → 旧</strong>排列；没有提供说明的版本只依据文件内容与时间排序，不补造历史。

## v3.1-up-into-bottom — 2026-11-04（顶部输入版（最新））

来源 <code>auto_craft/自学合成海龟 up into bottom/</code>、同名 ZIP 与桌面根目录的同名 ZIP；649 行。输入容器改到上方（pushItems/suckUp），产物仍向下丢；保留右侧唤醒。

- Git 标签：<code>turtle-autocraft-learn-v3.1-up-into-bottom</code>
- 版本目录：[versions/v3.1-up-into-bottom/](versions/v3.1-up-into-bottom/)
- 文件：[autocraft.lua](versions/v3.1-up-into-bottom/autocraft.lua)、[startup.lua](versions/v3.1-up-into-bottom/startup.lua)

## v3.1 — 2026-10-27（唤醒右侧版）

来源 <code>auto_craft/自学合成海龟V3.1/</code>、ZIP 与桌面的重复副本 <code>自学合成海龟V3.1/</code>；648 行。在 V3 基础上开机唤醒右侧的电脑/海龟，并每 30 秒复查一次。

- Git 标签：<code>turtle-autocraft-learn-v3.1</code>
- 版本目录：[versions/v3.1/](versions/v3.1/)
- 文件：[autocraft.lua](versions/v3.1/autocraft.lua)、[startup.lua](versions/v3.1/startup.lua)

## v3 — 2026-10-27（E 键 3×3 自学版）

来源 <code>auto_craft/自学合成海龟V3/</code> 与 ZIP；591 行。移除木桶：按 E 进入学习模式，把材料直接放在海龟自身 3×3，再按 E 合成并记录；失败则材料保持原样。

- Git 标签：<code>turtle-autocraft-learn-v3</code>
- 版本目录：[versions/v3/](versions/v3/)
- 文件：[autocraft.lua](versions/v3/autocraft.lua)、[startup.lua](versions/v3/startup.lua)

## v1 — 2026-10-23（最初自学版（木桶学习））

来源 <code>auto_craft/自学合成海龟/</code> 与 <code>auto_craft/自学合成海龟.zip</code>；536 行。顶部木桶中心 9 格放材料，海龟吸走、合成并记录；学习后询问批量上限 1–64。

- Git 标签：<code>turtle-autocraft-learn-v1</code>
- 版本目录：[versions/v1/](versions/v1/)
- 文件：[autocraft.lua](versions/v1/autocraft.lua)、[startup.lua](versions/v1/startup.lua)

## 归档说明

所有版本标签都指向本分支的同一个归档提交；版本内容以 <code>versions/</code> 目录为准。原始文件（包括重复副本与 ZIP）在 <code>originals/</code> 中保留。
