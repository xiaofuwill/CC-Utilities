# GitHub Recipe Access Tester — AEGIS 配方读取测试工具 — 协议与接口说明

**项目分支**：<code>gh-recipe-tester</code>　**版本**：<code>v1.0.0</code>

[README.md](README.md) · [CHANGELOG.md](CHANGELOG.md) · [SOURCE-MAP.md](SOURCE-MAP.md) · [NOTICE.md](NOTICE.md) · [LICENSE](LICENSE)

## 配置文件
| 文件 | 内容 |
| --- | --- |
| <code>gh_test_config.json</code> | 仓库（<code>repo</code>，owner/repo 形式）与 <code>token</code> |
| <code>gh_recipe_cache.json</code> | 已下载/解析的配方缓存，用于缓存测试与减少重复请求 |

## GitHub API
- 读取仓库目录/文件：<code>GET https://api.github.com/repos/&lt;owner&gt;/&lt;repo&gt;/contents/...</code>。
- 限流查询：<code>GET https://api.github.com/rate_limit</code>。
- 请求头（源码可见）：<code>Authorization: token &lt;token&gt;</code>、<code>Accept: application/vnd.github.v3+json</code>、<code>User-Agent: RecipeTester-CC</code>。
- 只读：未见对 GitHub 的写操作。

## 配方文件预期
工具面向 AEGIS 导出的配方 JSON（见本仓库 <code>aegis-recipe-data</code> 分支的 <code>factory_recipes.json</code>）：顶层通常含 <code>recipes</code>、<code>alt_recipes</code>、<code>fluid_recipes</code>、<code>fluid_alt_recipes</code> 等对象。工具会下载并解析这些内容，测量耗时、检查缓存命中与限流状态。

## 缓存与限流
- 解析后的配方写入本地缓存文件，供“查询是否有配方/缓存测试”使用。
- 限流菜单读取 GitHub <code>/rate_limit</code> 并显示剩余额度。
- 源码中的 token 示例（如 <code>ghp_xxxxxxxxxx</code>）为占位符，不是真实凭据。

## 相关文档

- [README.md](README.md) — 简介、版本与使用步骤
- [SOURCE-MAP.md](SOURCE-MAP.md) — 原始文件与 versions/ 的对应
- [CHANGELOG.md](CHANGELOG.md) — 新旧版本与差异说明

## 来源与声明

- 来源：桌面单文件 <code>gh_test.lua</code>（v1.0.0，20,606 B，2026-09-13），完整保存在本分支 <code>originals/gh_test.lua</code>。
- 工具针对 AEGIS 导出的配方数据；AEGIS 主电脑与整合包不在本仓库。按作者说明本程序由 AI 开发。

本文件由归档整理生成，用于说明接口；具体实现以 <code>versions/</code> 与 <code>originals/</code> 中的源码为准。根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。
