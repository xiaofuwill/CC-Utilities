# GitHub Recipe Access Tester — AEGIS 配方读取测试工具

**项目分支**：<code>gh-recipe-tester</code>　**版本（旧 → 新）**：<code>v1.0.0</code>

**发布标签**：<code>gh-recipe-tester-v1.0.0</code>　**原始文件**：<code>originals/</code>　**协议**：[PROTOCOL.md](PROTOCOL.md)

> **AI 开发声明**：根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。

## 简介

运行在 CC 电脑上的只读测试工具，用于检查从 GitHub 仓库读取 AEGIS 配方文件的稳定性。提供配置、列文件、下载并解析、基准测试、限流检查、配方存在性查询与缓存测试等菜单。只使用 GitHub 读取端点（contents、rate_limit），不会修改远端仓库。

## 版本

| 版本 | 日期 | 定位 |
| --- | --- | --- |
| [<code>v1.0.0</code>](versions/v1.0.0/) | 2026-09-13（文件时间） | 最新（唯一提供版本） |

### 版本说明

#### v1.0.0 — 最新（唯一提供版本）

- 日期：2026-09-13（文件时间）
- 说明：源码头部/打印版本均为 1.0.0；675 行。源码示例 token 为占位字符串，非真实令牌。
- 文件：[gh_test.lua](versions/v1.0.0/gh_test.lua)
- Git 标签：<code>gh-recipe-tester-v1.0.0</code>

## 使用说明

### 安装与运行
- 把 <code>gh_test.lua</code> 复制为程序 <code>gh_test</code>。
- 运行 <code>gh_test</code> 进入交互菜单；<code>gh_test &lt;owner/repo&gt; [token]</code> 可直接指定仓库与 token。
- 首次运行时在菜单中配置仓库 <code>owner/repo</code> 与 token；配置保存在 <code>gh_test_config.json</code>，配方缓存写入 <code>gh_recipe_cache.json</code>。
- 建议使用只读 token（fine-grained contents:read 或经典 token 的只读权限）；公开仓库的只读请求是否可匿名访问取决于源码实现。
- 两个配置文件均为运行时生成，不应提交真实 token；分支 .gitignore 已忽略它们。

### 菜单功能
配置、查看配置、列文件、下载解析、基准测试、限流检查、查询是否有配方、缓存测试（具体菜单编号与流程以源码为准）。

## 协议与接口

接口、方向、配置/数据文件与消息格式见 [PROTOCOL.md](PROTOCOL.md)。

## 已知限制

- 归档时未实际访问 GitHub API，未验证当前 rate_limit 语义、缓存失效策略或大文件读取上限。
- 配置中的 token 为明文；仓库不包含任何真实 token。
- 没有实机运行记录；菜单行为与缓存格式以源码为准。
- 公共仓库的匿名访问、私有仓库权限、token 类型需要在目标环境自行确认。

## 原始文件与来源

- 来源：桌面单文件 <code>gh_test.lua</code>（v1.0.0，20,606 B，2026-09-13），完整保存在本分支 <code>originals/gh_test.lua</code>。
- 工具针对 AEGIS 导出的配方数据；AEGIS 主电脑与整合包不在本仓库。按作者说明本程序由 AI 开发。

本分支的原始文件按桌面来源路径原样保存在 <code>originals/</code>，逐文件映射见 [SOURCE-MAP.md](SOURCE-MAP.md)，校验值见 [SHA256SUMS.txt](SHA256SUMS.txt)。文件可在 [versions/](versions/) 下直接取用；归档生成的文档与说明不属于原始资料。

## 文档

- [PROTOCOL.md](PROTOCOL.md) — 协议与接口
- [CHANGELOG.md](CHANGELOG.md) — 版本记录与新旧关系
- [SOURCE-MAP.md](SOURCE-MAP.md) — 原始路径与版本文件映射
- [NOTICE.md](NOTICE.md) — 来源、AI 声明与第三方说明
- [LICENSE](LICENSE) — GNU GPL v3

## 许可证

本分支按 GNU General Public License v3.0（GPL-3.0）发布，全文见 [LICENSE](LICENSE)。根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。
