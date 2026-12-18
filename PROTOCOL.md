# CC Git Uploader — GitHub 文件上传器 — 协议与接口说明

**项目分支**：<code>cc-git-uploader</code>　**版本**：<code>v1.0.0</code>

[README.md](README.md) · [CHANGELOG.md](CHANGELOG.md) · [SOURCE-MAP.md](SOURCE-MAP.md) · [NOTICE.md](NOTICE.md) · [LICENSE](LICENSE)

## 配置文件 git_upload_cfg.json
默认配置（源码 Cfg）：
| 键 | 默认 | 含义 |
| --- | --- | --- |
| <code>repo</code> | 空 | 目标仓库，格式 owner/repo |
| <code>token</code> | 空 | GitHub 访问令牌（明文保存） |
| <code>branch</code> | 空 | 目标分支（具体空值行为以源码为准） |
| <code>prefix</code> | 空 | 上传到仓库中的路径前缀 |
| <code>startDir</code> | <code>/</code> | 本地文件浏览起始目录 |
| <code>useMonitor</code> | true | 是否使用监视器 |
| <code>keepStructure</code> | false | 上传目录时是否保留目录结构 |
| <code>gitDataApi</code> | true | 是否允许大文件使用 Git Data API |

## GitHub API
- API 基址：<code>https://api.github.com/repos/&lt;owner&gt;/&lt;repo&gt;</code>。
- 请求头：<code>Authorization: token &lt;token&gt;</code>（token 已 trim）；JSON 请求/响应。
- 小文件（≤ 1 MB，即 1024×1024 字节）使用 Contents API：
  - 先用 <code>GET /repos/{owner}/{repo}/contents/{path}?ref={branch}</code> 查询已有文件和 sha。
  - 再用 <code>PUT /repos/{owner}/{repo}/contents/{path}</code>，JSON 含 base64 编码的 <code>content</code>、<code>message</code>、<code>branch</code>，更新时带 <code>sha</code>。
- 大文件使用 Git Data API：
  1. <code>GET /repos/{owner}/{repo}/git/ref/heads/{branch}</code> 获取当前 head。
  2. <code>GET /repos/{owner}/{repo}/git/commits/{commitSha}</code> 获取 base tree。
  3. <code>POST /repos/{owner}/{repo}/git/blobs</code>（<code>encoding: "base64"</code>）创建 blob。
  4. <code>POST /repos/{owner}/{repo}/git/trees</code> 创建新 tree。
  5. <code>POST /repos/{owner}/{repo}/git/commits</code> 创建新 commit。
  6. <code>PATCH /repos/{owner}/{repo}/git/refs/heads/{branch}</code> 更新分支。
- 浏览远端：<code>GET /repos/{owner}/{repo}/contents/{path}?ref={branch}</code>。
- 源码还包含连接测试/权限查询逻辑（如 <code>/user</code>）；具体请求顺序与错误处理见源码。

## 上传行为
- 单文件或目录到达目标路径 = <code>prefix</code> + 相对路径（是否保留本地层级由 <code>keepStructure</code> 决定）。
- 上传操作不删除远端已有文件；重复上传同名文件时通过 Contents API 的 sha 更新（大文件通过 Git Data API 新 commit 快照）。
- 覆盖同一路径会产生新的 commit。

## 相关文档

- [README.md](README.md) — 简介、版本与使用步骤
- [SOURCE-MAP.md](SOURCE-MAP.md) — 原始文件与 versions/ 的对应
- [CHANGELOG.md](CHANGELOG.md) — 新旧版本与差异说明

## 来源与声明

- 来源：桌面单文件 <code>git_upload.lua</code>（v1.0.0，51,979 B，2026-09-22），完整保存在本分支 <code>originals/git_upload.lua</code>。
- 按作者说明本程序由 AI 开发；源码中的 GitHub API 端点和内容摘录来自公开 API 用法，不包含真实 token。
- 本仓库不含任何 GitHub 官方背书；GitHub 为其各自权利人的商标。

本文件由归档整理生成，用于说明接口；具体实现以 <code>versions/</code> 与 <code>originals/</code> 中的源码为准。根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。
