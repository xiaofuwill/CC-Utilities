# 原始文件与版本映射 — AEGIS Schematic Remote — 监视器远程 UI

[README.md](README.md) · [PROTOCOL.md](PROTOCOL.md) · [CHANGELOG.md](CHANGELOG.md) · [NOTICE.md](NOTICE.md)

本分支的所有原始文件由桌面资料逐字节复制，保留桌面上的相对路径（在分支根目录的 <code>originals/</code> 下）。下表说明 <code>versions/</code> 中每个可部署文件来自哪份原件。

## versions 文件与原始来源

### v2.0.0

- [versions/v2.0.0/schematic_ui.lua](versions/v2.0.0/schematic_ui.lua) ← <code>originals/schematic_ui.lua</code>

### v2.2.0

- 由 <code>originals/schematic-craft-ui.zip</code> 解压得到：
  - [versions/v2.2.0/schematic_craft_ui.lua](versions/v2.2.0/schematic_craft_ui.lua) ← ZIP 内 <code>schematic-craft-ui/schematic_craft_ui.lua</code>
  - [versions/v2.2.0/startup.lua](versions/v2.2.0/startup.lua) ← ZIP 内 <code>schematic-craft-ui/startup.lua</code>

## 原件清单

| 分支内原始路径 | 所属版本（originals 列表） |
| --- | --- |
| <code>originals/schematic_ui.lua</code> | <code>v2.0.0</code> |
| <code>originals/schematic-craft-ui.zip</code> | <code>v2.2.0</code> |

说明：桌面上的重复副本与原始 ZIP 都保留；同一文件在多个桌面副本中出现时，各自保留在 <code>originals/</code>。归档生成的说明文件、版本解压副本不计入原始 115 个文件。全部原件与版本文件的 SHA-256 校验值在 [SHA256SUMS.txt](SHA256SUMS.txt)。
