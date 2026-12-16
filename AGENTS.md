# 仓库开发指南

## 源码位置与写法规范

- 技能源码统一放在 `skills/<category>/<skill-name>/SKILL.md`，配套文件放在同一目录下。不要直接去改技能的安装目录。参考资料和方案文档放在 `docs/` 下。
- 技能目录名用全小写加连字符（如 `requirement-clarification`）。技能正文用清晰、自然、面向行动的简体中文编写，并写明触发条件。技能名（frontmatter 中的 `name`）保持小写英文连字符格式；`openai.yaml` 中的展示名和描述用清晰易懂的简体中文（必要时保留英文专有名词）。
- Shell 脚本统一用 Bash，开头加 `set -euo pipefail`。

## Rules 管理

- Cursor 规则源码只放在根目录的 `rules/` 下，不建子目录。每条规则单独一个 `.mdc` 文件，文件名全小写加连字符。
- 规则内容用简洁明了的简体中文编写，并写明触发条件。frontmatter 里包含 `description` 和 `alwaysApply`，需要按文件匹配触发时加上 `globs`。
- 安装规则使用 `npx rulesx add <source> --rule '*.mdc'`，这会把规则复制到目标项目的 `.cursor/rules/` 下。`rulesx` 只提供 `add` 命令，重复执行会覆盖同名文件。不要创建指向本仓库源码的软链接，也不要直接去改目标项目里的副本。
- 安装前必须先拿到用户对本次操作的明确授权，先核对目标项目和规则范围。改动了源码、检查报错，或者其他文档里写着“需要同步”，都不算授权。规则未安装是正常状态。
- 安装时务必带上 `--rule '*.mdc'`。如果用 `--rule '*'`，会把根目录的 agent 文件也一并拷进目标项目。本文件（`AGENTS.md`）绝不能作为安装源。

## 安装与管理

- 技能的安装、更新、查看和卸载全部通过 `npx skills` 完成，由 CLI 统一管好安装位置和记录；不要手动建指向本仓库源码的软链接。
- `scripts/sync_to_local.sh` 和 `scripts/doctor.sh` 只负责安装或检查全局的 Codex `DESIGN.md`、Codex `AGENTS.md` 和 Claude `CLAUDE.md`。它们的源文件分别是 `DESIGN.md` 和 `AGENTS.root.md`（后者同时作为 Codex `AGENTS.md` 和 Claude `CLAUDE.md` 的源文件）。本文件（`AGENTS.md`）只用于指导本仓库开发，绝不能作为安装源。
- 安装或更新前必须先拿到用户对本次操作的明确授权。先核对范围和影响，只处理指定的技能和目标。改动源码、检查报错、以前装过，或其他文档里提到自动同步，都不算授权。技能未安装是正常状态。
- 没经用户明确同意，不要顺手改 shell 配置，也不要安装或修改全局 `AGENTS.md`。卸载时只删来源已确认的安装项和记录，删完检查有没有残留，并且不要擅自重装。

## 完成标准

核对所有改动、格式和相关引用，然后提交并成功推送到远端，才算完成。
