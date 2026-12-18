# 变更记录 — 拆潜影盒海龟 — 自动打开并清空潜影盒

本分支的版本与 Git 标签一一对应（标签名 = 项目分支名 + 连字符 + 版本名）。以下按<strong>新 → 旧</strong>排列；没有提供说明的版本只依据文件内容与时间排序，不补造历史。

## v3 — 2026-11-07 23:34（最新版（788 行））

来源 <code>拆潜影盒海龟/shulker-unbox/</code> 与 <code>拆潜影盒海龟.zip</code>。改用开放侧规则与侧签名：front 是唯一空气/潜影盒侧时直接面向；否则取非前三侧签名，邻接 turtle 归一为 turtle，front 不参与。

- Git 标签：<code>turtle-shulker-unbox-v3</code>
- 版本目录：[versions/v3/](versions/v3/)
- 文件：[unbox.lua](versions/v3/unbox.lua)、[startup.lua](versions/v3/startup.lua)

## v2 — 2026-11-07 22:01（第二版（708 行））

来源 <code>旧版海龟/拆盒海龟/shulker-unbox/</code> 与 <code>旧版海龟/拆盒海龟.zip</code>。增加单姿态唤醒与地标朝向恢复。

- Git 标签：<code>turtle-shulker-unbox-v2</code>
- 版本目录：[versions/v2/](versions/v2/)
- 文件：[unbox.lua](versions/v2/unbox.lua)、[startup.lua](versions/v2/startup.lua)

## v1 — 2026-11-06 11:02（旧版（600 行））

来源 <code>旧版海龟/shulker-unbox/shulker-unbox/</code> 与 ZIP。源码注释提示 <code>turtle.inspect</code> 仅返回 name/state/tags。

- Git 标签：<code>turtle-shulker-unbox-v1</code>
- 版本目录：[versions/v1/](versions/v1/)
- 文件：[unbox.lua](versions/v1/unbox.lua)、[startup.lua](versions/v1/startup.lua)

## 归档说明

所有版本标签都指向本分支的同一个归档提交；版本内容以 <code>versions/</code> 目录为准。原始文件（包括重复副本与 ZIP）在 <code>originals/</code> 中保留。
