# 原始文件与版本映射 — SmartSorter 物品整理程序

[README.md](README.md) · [PROTOCOL.md](PROTOCOL.md) · [CHANGELOG.md](CHANGELOG.md) · [NOTICE.md](NOTICE.md)

本分支的所有原始文件由桌面资料逐字节复制，保留桌面上的相对路径（在分支根目录的 <code>originals/</code> 下）。下表说明 <code>versions/</code> 中每个可部署文件来自哪份原件。

## versions 文件与原始来源

### v1.2.1

- [versions/v1.2.1/sort.lua](versions/v1.2.1/sort.lua) ← <code>originals/仓库整理1.2.1/SmartSorter/sort.lua</code>
- [versions/v1.2.1/startup.lua](versions/v1.2.1/startup.lua) ← <code>originals/仓库整理1.2.1/SmartSorter/startup.lua</code>
- [versions/v1.2.1/README.md](versions/v1.2.1/README.md) ← <code>originals/仓库整理1.2.1/SmartSorter/README.md</code>
- [versions/v1.2.1/说明书.md](versions/v1.2.1/说明书.md) ← <code>originals/仓库整理1.2.1/SmartSorter/说明书.md</code>
- [versions/v1.2.1/tests/benchmark.lua](versions/v1.2.1/tests/benchmark.lua) ← <code>originals/仓库整理1.2.1/SmartSorter/tests/benchmark.lua</code>
- [versions/v1.2.1/tests/demo.lua](versions/v1.2.1/tests/demo.lua) ← <code>originals/仓库整理1.2.1/SmartSorter/tests/demo.lua</code>
- [versions/v1.2.1/tests/harness.lua](versions/v1.2.1/tests/harness.lua) ← <code>originals/仓库整理1.2.1/SmartSorter/tests/harness.lua</code>
- [versions/v1.2.1/tests/mock_cc.lua](versions/v1.2.1/tests/mock_cc.lua) ← <code>originals/仓库整理1.2.1/SmartSorter/tests/mock_cc.lua</code>
- [versions/v1.2.1/tests/startup_spec.lua](versions/v1.2.1/tests/startup_spec.lua) ← <code>originals/仓库整理1.2.1/SmartSorter/tests/startup_spec.lua</code>
- [versions/v1.2.1/tests/stress.lua](versions/v1.2.1/tests/stress.lua) ← <code>originals/仓库整理1.2.1/SmartSorter/tests/stress.lua</code>
- [versions/v1.2.1/tests/run_tests.py](versions/v1.2.1/tests/run_tests.py) ← <code>originals/仓库整理1.2.1/SmartSorter/tests/run_tests.py</code>
- [versions/v1.2.1/tests/run_bench.py](versions/v1.2.1/tests/run_bench.py) ← <code>originals/仓库整理1.2.1/SmartSorter/tests/run_bench.py</code>
- [versions/v1.2.1/tests/run_demo.py](versions/v1.2.1/tests/run_demo.py) ← <code>originals/仓库整理1.2.1/SmartSorter/tests/run_demo.py</code>
- [versions/v1.2.1/tests/run_startup.py](versions/v1.2.1/tests/run_startup.py) ← <code>originals/仓库整理1.2.1/SmartSorter/tests/run_startup.py</code>
- [versions/v1.2.1/tests/run_stress.py](versions/v1.2.1/tests/run_stress.py) ← <code>originals/仓库整理1.2.1/SmartSorter/tests/run_stress.py</code>

## 原件清单

| 分支内原始路径 | 所属版本（originals 列表） |
| --- | --- |
| <code>originals/仓库整理1.2.1/SmartSorter/README.md</code> | <code>v1.2.1</code> |
| <code>originals/仓库整理1.2.1/SmartSorter/sort.lua</code> | <code>v1.2.1</code> |
| <code>originals/仓库整理1.2.1/SmartSorter/startup.lua</code> | <code>v1.2.1</code> |
| <code>originals/仓库整理1.2.1/SmartSorter/说明书.md</code> | <code>v1.2.1</code> |
| <code>originals/仓库整理1.2.1/SmartSorter/tests/benchmark.lua</code> | <code>v1.2.1</code> |
| <code>originals/仓库整理1.2.1/SmartSorter/tests/demo.lua</code> | <code>v1.2.1</code> |
| <code>originals/仓库整理1.2.1/SmartSorter/tests/harness.lua</code> | <code>v1.2.1</code> |
| <code>originals/仓库整理1.2.1/SmartSorter/tests/mock_cc.lua</code> | <code>v1.2.1</code> |
| <code>originals/仓库整理1.2.1/SmartSorter/tests/run_bench.py</code> | <code>v1.2.1</code> |
| <code>originals/仓库整理1.2.1/SmartSorter/tests/run_demo.py</code> | <code>v1.2.1</code> |
| <code>originals/仓库整理1.2.1/SmartSorter/tests/run_startup.py</code> | <code>v1.2.1</code> |
| <code>originals/仓库整理1.2.1/SmartSorter/tests/run_stress.py</code> | <code>v1.2.1</code> |
| <code>originals/仓库整理1.2.1/SmartSorter/tests/run_tests.py</code> | <code>v1.2.1</code> |
| <code>originals/仓库整理1.2.1/SmartSorter/tests/startup_spec.lua</code> | <code>v1.2.1</code> |
| <code>originals/仓库整理1.2.1/SmartSorter/tests/stress.lua</code> | <code>v1.2.1</code> |

说明：桌面上的重复副本与原始 ZIP 都保留；同一文件在多个桌面副本中出现时，各自保留在 <code>originals/</code>。归档生成的说明文件、版本解压副本不计入原始 115 个文件。全部原件与版本文件的 SHA-256 校验值在 [SHA256SUMS.txt](SHA256SUMS.txt)。
