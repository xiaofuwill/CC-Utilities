# 版本与发布约定

本仓库用<strong>分支区分项目</strong>、用<strong>分支内 versions/ 目录与 Git 标签区分版本</strong>。共 21 个项目分支、<code>38</code> 个版本、21 个 GitHub Release；标签总数 39（含氧化铜海龟聚合发布标签 <code>turtle-copper-miner-variants</code>）。

## 版本标签

- 每个版本都有标签：<code>项目分支名-版本名</code>，例如 <code>smart-sorter-v1.2.1</code>、<code>cc-gate-alarm-v3.0-current-2026-10-07</code>。
- 每个项目分支只有一个归档提交，全部版本标签都指向该提交；版本内容由 <code>versions/&lt;版本名&gt;/</code> 区分。
- 无独立版本号的原件使用 <code>snapshot-YYYY-MM-DD</code> 标签；时间取自文件/ZIP 日期或数据导出日期（见各分支）。
- 并列变体（<code>turtle-copper-miner</code>）的三个标签不代表新旧；其 Release 使用额外的聚合标签 <code>turtle-copper-miner-variants</code>，并附三个版本的压缩包。

## 分支、版本与发布

| 项目分支 | 版本（旧 → 新或并列变体） | 发布标签 |
| --- | --- | --- |
| <code>smart-sorter</code> | <code>v1.2.1</code> | <code>smart-sorter-v1.2.1</code> |
| <code>cc-gate-alarm</code> | <code>v3.0-source-2026-08-24</code> → <code>v3.0-revised-2026-08-24</code> → <code>v3.0-record-2026-08-25</code> → <code>v3.0-final-2026-08-25</code> → <code>v3.0-current-2026-10-07</code> | <code>cc-gate-alarm-v3.0-current-2026-10-07</code> |
| <code>schematic-remote-ui</code> | <code>v2.0.0</code> → <code>v2.2.0</code> | <code>schematic-remote-ui-v2.2.0</code> |
| <code>cc-git-uploader</code> | <code>v1.0.0</code> | <code>cc-git-uploader-v1.0.0</code> |
| <code>gh-recipe-tester</code> | <code>v1.0.0</code> | <code>gh-recipe-tester-v1.0.0</code> |
| <code>player-tracker</code> | <code>snapshot-2026-08-30</code> | <code>player-tracker-snapshot-2026-08-30</code> |
| <code>aegis-keep-trigger</code> | <code>v1.1</code> | <code>aegis-keep-trigger-v1.1</code> |
| <code>create-package-inspector</code> | <code>snapshot-2026-08-30</code> | <code>create-package-inspector-snapshot-2026-08-30</code> |
| <code>barrel-brew-monitor</code> | <code>snapshot-2026-08-24</code> | <code>barrel-brew-monitor-snapshot-2026-08-24</code> |
| <code>aegis-recipe-data</code> | <code>snapshot-2026-09-06</code> | <code>aegis-recipe-data-snapshot-2026-09-06</code> |
| <code>turtle-autocraft-barrel</code> | <code>v1</code> → <code>v2</code> | <code>turtle-autocraft-barrel-v2</code> |
| <code>turtle-autocraft-controller</code> | <code>snapshot-2026-08-10</code> | <code>turtle-autocraft-controller-snapshot-2026-08-10</code> |
| <code>turtle-autocraft-learn</code> | <code>v1</code> → <code>v3</code> → <code>v3.1</code> → <code>v3.1-up-into-bottom</code> | <code>turtle-autocraft-learn-v3.1-up-into-bottom</code> |
| <code>turtle-autocraft-dual-source</code> | <code>v1</code> → <code>v2</code> | <code>turtle-autocraft-dual-source-v2</code> |
| <code>turtle-decompose</code> | <code>v1</code> → <code>v2</code> | <code>turtle-decompose-v2</code> |
| <code>turtle-saw-filter</code> | <code>v1</code> → <code>v2</code> → <code>v3</code> | <code>turtle-saw-filter-v3</code> |
| <code>turtle-shulker-unbox</code> | <code>v1</code> → <code>v2</code> → <code>v3</code> | <code>turtle-shulker-unbox-v3</code> |
| <code>turtle-copper-miner</code> | <code>stage1-mottled</code>、<code>stage2-weathered</code>、<code>stage3-oxidized</code>（并列） | <code>turtle-copper-miner-variants</code> |
| <code>turtle-item-collector</code> | <code>snapshot-2026-11-06</code> | <code>turtle-item-collector-snapshot-2026-11-06</code> |
| <code>turtle-front-pickup</code> | <code>snapshot-2026-11-17</code> | <code>turtle-front-pickup-snapshot-2026-11-17</code> |
| <code>turtle-place-block</code> | <code>v1.1</code> | <code>turtle-place-block-v1.1</code> |

每个 Release 的附件为该项目所有版本的独立压缩包：<code>&lt;项目分支&gt;-&lt;版本&gt;.zip</code>。包内顶层目录为 <code>&lt;项目分支&gt;-&lt;版本&gt;/</code>，包含该版本的 README.md、PROTOCOL.md、CHANGELOG.md、NOTICE.md、LICENSE 与 <code>files/</code>（该版本的可部署文件）。原始文件（可能含重复副本和 ZIP）只在仓库分支的 <code>originals/</code> 中，不放入版本压缩包。

## 如何选择版本

- 先按项目表进入分支，阅读 README 中的“版本”和“已知限制”；“旧版/新版”来自原资料说明、文件时间、行数与功能差异，不代表本项目做过完整兼容性测试。
- 需要旧版：在 <code>versions/</code> 下选择对应的旧标签目录，或从 Release 附件下载该版本压缩包。
- 需要最新版：使用每个分支最后一个版本（分支 README 会标注）；氧化铜海龟请按目标氧化阶段选择，不存在“最新”。
- <code>cc-gate-alarm</code> 只有当前版与“最终版”等五个快照，当前版相对最终版仅三处小差异；<code>schematic-remote-ui</code> 的旧/新版 rednet 发现方式不同，需端到端保持匹配。

## 原始文件的边界

- 桌面只提供了上述版本；未提供的版本（例如 SmartSorter v1.0/v1.2、海龟自学系列缺失的 v2 等）不补造。
- 所有版本标签指向同一分支提交是归档选择：单提交便于保持每个项目独立，不表示这些版本在历史上同时产生。
- 归档新增文档可能修正链接或补充说明，但不改动 <code>originals/</code> 原件。需要核对原始字节请以 <code>originals/</code> 与 SHA-256 为准。
