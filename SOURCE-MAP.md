# 原始文件与版本映射 — 氧化铜采集海龟 — 斑驳/锈蚀/完全氧化三阶段变体

[README.md](README.md) · [PROTOCOL.md](PROTOCOL.md) · [CHANGELOG.md](CHANGELOG.md) · [NOTICE.md](NOTICE.md)

本分支的所有原始文件由桌面资料逐字节复制，保留桌面上的相对路径（在分支根目录的 <code>originals/</code> 下）。下表说明 <code>versions/</code> 中每个可部署文件来自哪份原件。

## versions 文件与原始来源

### stage1-mottled

- [versions/stage1-mottled/copper_exposed.lua](versions/stage1-mottled/copper_exposed.lua) ← <code>originals/海龟项目汇总/氧化铜海龟/copper-miner/斑驳/copper_exposed.lua</code>
- [versions/stage1-mottled/startup.lua](versions/stage1-mottled/startup.lua) ← <code>originals/海龟项目汇总/氧化铜海龟/copper-miner/斑驳/startup.lua</code>

### stage2-weathered

- [versions/stage2-weathered/copper_weathered.lua](versions/stage2-weathered/copper_weathered.lua) ← <code>originals/海龟项目汇总/氧化铜海龟/copper-miner/锈蚀/copper_weathered.lua</code>
- [versions/stage2-weathered/startup.lua](versions/stage2-weathered/startup.lua) ← <code>originals/海龟项目汇总/氧化铜海龟/copper-miner/锈蚀/startup.lua</code>

### stage3-oxidized

- [versions/stage3-oxidized/copper_oxidized.lua](versions/stage3-oxidized/copper_oxidized.lua) ← <code>originals/海龟项目汇总/氧化铜海龟/copper-miner/完全氧化/copper_oxidized.lua</code>
- [versions/stage3-oxidized/startup.lua](versions/stage3-oxidized/startup.lua) ← <code>originals/海龟项目汇总/氧化铜海龟/copper-miner/完全氧化/startup.lua</code>

## 原件清单

| 分支内原始路径 | 所属版本（originals 列表） |
| --- | --- |
| <code>originals/海龟项目汇总/氧化铜海龟/copper-miner/斑驳/copper_exposed.lua</code> | <code>stage1-mottled</code> |
| <code>originals/海龟项目汇总/氧化铜海龟/copper-miner/斑驳/startup.lua</code> | <code>stage1-mottled</code> |
| <code>originals/海龟项目汇总/氧化铜海龟.zip</code> | <code>stage1-mottled</code> |
| <code>originals/海龟项目汇总/氧化铜海龟/copper-miner/锈蚀/copper_weathered.lua</code> | <code>stage2-weathered</code> |
| <code>originals/海龟项目汇总/氧化铜海龟/copper-miner/锈蚀/startup.lua</code> | <code>stage2-weathered</code> |
| <code>originals/海龟项目汇总/氧化铜海龟/copper-miner/完全氧化/copper_oxidized.lua</code> | <code>stage3-oxidized</code> |
| <code>originals/海龟项目汇总/氧化铜海龟/copper-miner/完全氧化/startup.lua</code> | <code>stage3-oxidized</code> |

说明：桌面上的重复副本与原始 ZIP 都保留；同一文件在多个桌面副本中出现时，各自保留在 <code>originals/</code>。归档生成的说明文件、版本解压副本不计入原始 115 个文件。全部原件与版本文件的 SHA-256 校验值在 [SHA256SUMS.txt](SHA256SUMS.txt)。
