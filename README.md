# CC Git Uploader — GitHub 文件上传器

**项目分支**：<code>cc-git-uploader</code>　**版本（旧 → 新）**：<code>v1.0.0</code>

**发布标签**：<code>cc-git-uploader-v1.0.0</code>　**原始文件**：<code>originals/</code>　**协议**：[PROTOCOL.md](PROTOCOL.md)

> **AI 开发声明**：根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。

## 简介

在 ComputerCraft 电脑上运行的 GitHub 上传工具。提供终端/监视器界面浏览本地文件与远端目录，选择文件或目录后上传到指定仓库分支；小文件（≤1 MB）走 Contents API，大文件走 Git Data API。配置（含 token）保存在本地 <code>git_upload_cfg.json</code>。

## 版本

| 版本 | 日期 | 定位 |
| --- | --- | --- |
| [<code>v1.0.0</code>](versions/v1.0.0/) | 2026-09-22（文件时间） | 最新（唯一提供版本） |

### 版本说明

#### v1.0.0 — 最新（唯一提供版本）

- 日期：2026-09-22（文件时间）
- 说明：源码头部与版本打印均为 1.0.0；1,352 行。包含占位 token 文案（非真实凭据），原样保留。
- 文件：[git_upload.lua](versions/v1.0.0/git_upload.lua)
- Git 标签：<code>cc-git-uploader-v1.0.0</code>

## 使用说明

### 安装与启动
- 把 <code>git_upload.lua</code> 复制为程序 <code>git_upload</code>（CC 可解析 .lua 扩展名）。
- 运行 <code>git_upload</code> 进入交互界面；<code>git_upload &lt;local&gt; [remote]</code> 直接上传本地路径；<code>git_upload cfg</code> 进入设置。
- 首次使用在设置里填写仓库（<code>owner/repo</code> 形式）、分支、前缀、token 等。配置保存为 <code>git_upload_cfg.json</code>，**明文保存 token**，不要提交到任何仓库或分享给他人。
- 建议使用最小权限的 GitHub token（只需要目标仓库 Contents 读写权限的 fine-grained token 即可；经典 token 需 repo 权限）。

### 界面按键
| 键 | 功能 |
| --- | --- |
| Up / Down / PgUp / PgDn | 移动选择 |
| Enter | 打开目录或选择文件 |
| Backspace | 返回上级目录 |
| Space | 标记/取消标记文件 |
| U | 上传已标记文件 |
| S | 设置 |
| B | 浏览远端仓库 |
| R | 刷新 |
| H | 切换隐藏文件显示 |
| Q | 退出 |
支持监视器触摸。

## 协议与接口

接口、方向、配置/数据文件与消息格式见 [PROTOCOL.md](PROTOCOL.md)。

## 已知限制

- 归档时未实际调用 GitHub API，未验证当前 API 兼容性、大文件边界或速率限制；请先在小仓库测试。
- 配置以明文保存 token，务必不要提交 <code>git_upload_cfg.json</code>（分支 .gitignore 已忽略该文件）。
- 源码中的 <code>github_pat_</code> 是模式/示例文本，不是真实令牌；仓库中没有任何可用凭据。
- 未在实机录制交互流程；监视器触摸与键盘操作以源码为准。

## 原始文件与来源

- 来源：桌面单文件 <code>git_upload.lua</code>（v1.0.0，51,979 B，2026-09-22），完整保存在本分支 <code>originals/git_upload.lua</code>。
- 按作者说明本程序由 AI 开发；源码中的 GitHub API 端点和内容摘录来自公开 API 用法，不包含真实 token。
- 本仓库不含任何 GitHub 官方背书；GitHub 为其各自权利人的商标。

本分支的原始文件按桌面来源路径原样保存在 <code>originals/</code>，逐文件映射见 [SOURCE-MAP.md](SOURCE-MAP.md)，校验值见 [SHA256SUMS.txt](SHA256SUMS.txt)。文件可在 [versions/](versions/) 下直接取用；归档生成的文档与说明不属于原始资料。

## 文档

- [PROTOCOL.md](PROTOCOL.md) — 协议与接口
- [CHANGELOG.md](CHANGELOG.md) — 版本记录与新旧关系
- [SOURCE-MAP.md](SOURCE-MAP.md) — 原始路径与版本文件映射
- [NOTICE.md](NOTICE.md) — 来源、AI 声明与第三方说明
- [LICENSE](LICENSE) — GNU GPL v3

## 许可证

本分支按 GNU General Public License v3.0（GPL-3.0）发布，全文见 [LICENSE](LICENSE)。根据作者说明，本仓库收录的程序、测试、配置、数据与整理文档均为 AI 开发（由 AI 生成或辅助编写），作者负责提出需求、在游戏中试用与决定是否采用。AI 生成内容可能包含错误或未验证假设；使用前请自行审阅代码，并在可回滚的环境中测试。
