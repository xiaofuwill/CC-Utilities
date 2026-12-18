# 原始文件与版本映射 — 拆潜影盒海龟 — 自动打开并清空潜影盒

[README.md](README.md) · [PROTOCOL.md](PROTOCOL.md) · [CHANGELOG.md](CHANGELOG.md) · [NOTICE.md](NOTICE.md)

本分支的所有原始文件由桌面资料逐字节复制，保留桌面上的相对路径（在分支根目录的 <code>originals/</code> 下）。下表说明 <code>versions/</code> 中每个可部署文件来自哪份原件。

## versions 文件与原始来源

### v1

- [versions/v1/unbox.lua](versions/v1/unbox.lua) ← <code>originals/海龟项目汇总/旧版海龟/shulker-unbox/shulker-unbox/unbox.lua</code>
- [versions/v1/startup.lua](versions/v1/startup.lua) ← <code>originals/海龟项目汇总/旧版海龟/shulker-unbox/shulker-unbox/startup.lua</code>

### v2

- [versions/v2/unbox.lua](versions/v2/unbox.lua) ← <code>originals/海龟项目汇总/旧版海龟/拆盒海龟/shulker-unbox/unbox.lua</code>
- [versions/v2/startup.lua](versions/v2/startup.lua) ← <code>originals/海龟项目汇总/旧版海龟/拆盒海龟/shulker-unbox/startup.lua</code>

### v3

- [versions/v3/unbox.lua](versions/v3/unbox.lua) ← <code>originals/海龟项目汇总/拆潜影盒海龟/shulker-unbox/unbox.lua</code>
- [versions/v3/startup.lua](versions/v3/startup.lua) ← <code>originals/海龟项目汇总/拆潜影盒海龟/shulker-unbox/startup.lua</code>

## 原件清单

| 分支内原始路径 | 所属版本（originals 列表） |
| --- | --- |
| <code>originals/海龟项目汇总/旧版海龟/shulker-unbox/shulker-unbox/unbox.lua</code> | <code>v1</code> |
| <code>originals/海龟项目汇总/旧版海龟/shulker-unbox/shulker-unbox/startup.lua</code> | <code>v1</code> |
| <code>originals/海龟项目汇总/旧版海龟/拆盒海龟/shulker-unbox/unbox.lua</code> | <code>v2</code> |
| <code>originals/海龟项目汇总/旧版海龟/拆盒海龟/shulker-unbox/startup.lua</code> | <code>v2</code> |
| <code>originals/海龟项目汇总/旧版海龟/拆盒海龟.zip</code> | <code>v2</code> |
| <code>originals/海龟项目汇总/拆潜影盒海龟/shulker-unbox/unbox.lua</code> | <code>v3</code> |
| <code>originals/海龟项目汇总/拆潜影盒海龟/shulker-unbox/startup.lua</code> | <code>v3</code> |
| <code>originals/海龟项目汇总/拆潜影盒海龟.zip</code> | <code>v3</code> |

说明：桌面上的重复副本与原始 ZIP 都保留；同一文件在多个桌面副本中出现时，各自保留在 <code>originals/</code>。归档生成的说明文件、版本解压副本不计入原始 115 个文件。全部原件与版本文件的 SHA-256 校验值在 [SHA256SUMS.txt](SHA256SUMS.txt)。
